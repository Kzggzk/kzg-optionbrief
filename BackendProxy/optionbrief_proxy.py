#!/usr/bin/env python3
"""OptionBrief (KZG Option House) Massive.com Caching Proxy.

Production-grade Python 3.12 standard-library HTTP caching relay designed to run
behind Nginx/Caddy TLS on the user's Singapore server (43.134.188.233).

Security invariants:
- Reads MASSIVE_API_KEY exclusively from environment variables (0600 systemd EnvironmentFile).
- Never hardcodes, logs, echoes, or exposes MASSIVE_API_KEY in responses, headers, or errors.
- Enforces strict anti-SSRF ticker validation (`^[A-Z0-9.\\-]{1,10}$`) before upstream URL building.
- Enforces per-IP token-bucket rate limiting and bounded LRU+TTL in-memory caching.
- Supports https://api.massive.com primary with automatic https://api.polygon.io fallback.
"""

from __future__ import annotations

import concurrent.futures
import datetime as dt
import hmac
import json
import logging
import math
import os
import re
import signal
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import OrderedDict
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any, Callable


SERVICE_NAME = "optionbrief-proxy"
SERVICE_VERSION = "1.1.0"

DEFAULT_HOST = "127.0.0.1"
DEFAULT_PORT = 18420
DEFAULT_PRIMARY_UPSTREAM = "https://api.massive.com"
DEFAULT_FALLBACK_UPSTREAM = "https://api.polygon.io"
DEFAULT_UPSTREAM_TIMEOUT = 15.0
DEFAULT_RATE_LIMIT_RPS = 4.0
DEFAULT_RATE_LIMIT_BURST = 24.0
DEFAULT_CACHE_MAX_ENTRIES = 1024
MAX_SESSION_SUMMARY_SYMBOLS = 30
SESSION_SUMMARY_WORKERS = 6

TTL_MARKET_STATUS = 30.0
TTL_STOCK_SPOT = 30.0
TTL_OPTIONS_CHAIN = 60.0
TTL_SESSION_SUMMARY = 120.0
TTL_STOCK_AGGS = 300.0

DEFAULT_SUMMARY_SYMBOLS = [
    "SPY", "QQQ", "IWM", "NVDA", "TSLA", "AAPL", "MU", "AMD", "AMZN", "MSFT",
]

TICKER_RE = re.compile(r"^[A-Z0-9.\-]{1,10}$")
ISO_DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
ALLOWED_CONTRACT_TYPES = frozenset({"call", "put"})
ALLOWED_ORDERS = frozenset({"asc", "desc"})
ALLOWED_TIMESPANS = frozenset({"minute", "hour", "day", "week", "month"})
ALLOWED_CHAIN_SORTS = frozenset({
    "ticker",
    "expiration_date",
    "strike_price",
})
ALLOWED_UPSTREAM_HOSTS = frozenset({
    "api.massive.com",
    "api.polygon.io",
})

logging.basicConfig(
    level=os.environ.get("PROXY_LOG_LEVEL", "INFO").upper(),
    format="%(asctime)s %(levelname)s [%(name)s] %(message)s",
)
LOGGER = logging.getLogger(SERVICE_NAME)


def _utc_now_iso() -> str:
    return dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def _safe_float(value: Any, default: float = 0.0) -> float:
    if value is None or isinstance(value, bool):
        return default
    try:
        parsed = float(value)
    except (TypeError, ValueError):
        return default
    return parsed if math.isfinite(parsed) else default


def _safe_optional_float(value: Any) -> float | None:
    if value is None or isinstance(value, bool):
        return None
    try:
        parsed = float(value)
    except (TypeError, ValueError):
        return None
    return parsed if math.isfinite(parsed) else None


def _first_positive_float(*values: Any) -> float:
    for value in values:
        parsed = _safe_optional_float(value)
        if parsed is not None and parsed > 0.0:
            return parsed
    return 0.0


def _safe_int(value: Any, default: int = 0) -> int:
    if value is None or isinstance(value, bool):
        return default
    try:
        parsed = float(value)
    except (TypeError, ValueError):
        return default
    if not math.isfinite(parsed):
        return default
    return int(round(parsed))


def _validate_upstream_base(raw_url: str, default_url: str) -> str:
    candidate = (raw_url or "").strip().rstrip("/")
    if not candidate:
        return default_url
    parsed = urllib.parse.urlparse(candidate)
    if parsed.scheme != "https" or parsed.hostname not in ALLOWED_UPSTREAM_HOSTS:
        LOGGER.warning("Ignoring non-allowlisted upstream base URL; using default %s", default_url)
        return default_url
    return f"{parsed.scheme}://{parsed.netloc}"


def validate_symbol(raw_symbol: str) -> str | None:
    """Strict anti-SSRF ticker validation. Rejects slashes, percent-encoding, whitespace, etc."""
    if not raw_symbol or len(raw_symbol) > 10:
        return None
    # Reject percent-encoded or non-ASCII characters explicitly before uppercasing.
    if not raw_symbol.isascii():
        return None
    normalized = raw_symbol.upper()
    if ".." in normalized:
        return None
    if not TICKER_RE.fullmatch(normalized):
        return None
    return normalized


def validate_iso_date(raw_date: str) -> str | None:
    if not raw_date or not ISO_DATE_RE.fullmatch(raw_date):
        return None
    try:
        dt.date.fromisoformat(raw_date)
    except ValueError:
        return None
    return raw_date


class ProxyError(Exception):
    """Structured HTTP error that never leaks secrets."""

    def __init__(self, status: int, code: str, message: str, retry_after: int | None = None):
        super().__init__(message)
        self.status = status
        self.code = code
        self.message = message
        self.retry_after = retry_after


class TTLCache:
    """Thread-safe bounded LRU + TTL cache with single-flight key locking."""

    def __init__(self, max_entries: int = DEFAULT_CACHE_MAX_ENTRIES) -> None:
        self._max_entries = max(16, max_entries)
        self._data: OrderedDict[str, tuple[float, Any]] = OrderedDict()
        self._lock = threading.Lock()
        self._inflight_locks: dict[str, threading.Lock] = {}
        self._hits = 0
        self._misses = 0
        self._evictions = 0

    def get(self, key: str) -> tuple[bool, Any]:
        now = time.monotonic()
        with self._lock:
            entry = self._data.get(key)
            if entry is None:
                self._misses += 1
                return False, None
            expires_at, payload = entry
            if now >= expires_at:
                del self._data[key]
                self._misses += 1
                return False, None
            self._data.move_to_end(key)
            self._hits += 1
            return True, payload

    def set(self, key: str, value: Any, ttl_seconds: float) -> None:
        expires_at = time.monotonic() + max(1.0, ttl_seconds)
        with self._lock:
            if key in self._data:
                self._data.move_to_end(key)
            self._data[key] = (expires_at, value)
            while len(self._data) > self._max_entries:
                self._data.popitem(last=False)
                self._evictions += 1

    def get_or_compute(
        self,
        key: str,
        ttl_seconds: float,
        producer: Callable[[], Any],
    ) -> tuple[Any, bool]:
        hit, cached = self.get(key)
        if hit:
            return cached, True

        with self._lock:
            key_lock = self._inflight_locks.get(key)
            if key_lock is None:
                key_lock = threading.Lock()
                self._inflight_locks[key] = key_lock

        with key_lock:
            hit, cached = self.get(key)
            if hit:
                return cached, True
            fresh = producer()
            self.set(key, fresh, ttl_seconds)
            return fresh, False

    def stats(self) -> dict[str, int]:
        now = time.monotonic()
        with self._lock:
            expired_keys = [k for k, (exp, _) in self._data.items() if now >= exp]
            for k in expired_keys:
                del self._data[k]
            return {
                "entries": len(self._data),
                "max_entries": self._max_entries,
                "hits": self._hits,
                "misses": self._misses,
                "evictions": self._evictions,
            }


class TokenBucketLimiter:
    """Thread-safe per-IP token bucket rate limiter with periodic stale-bucket pruning."""

    def __init__(self, rate_per_sec: float, burst: float, max_ips: int = 8192) -> None:
        self._rate = max(0.1, rate_per_sec)
        self._burst = max(1.0, burst)
        self._max_ips = max(128, max_ips)
        self._buckets: OrderedDict[str, tuple[float, float]] = OrderedDict()
        self._lock = threading.Lock()

    def allow(self, client_ip: str) -> tuple[bool, float]:
        now = time.monotonic()
        with self._lock:
            tokens, last_ts = self._buckets.get(client_ip, (self._burst, now))
            elapsed = max(0.0, now - last_ts)
            tokens = min(self._burst, tokens + elapsed * self._rate)

            if tokens >= 1.0:
                tokens -= 1.0
                self._buckets[client_ip] = (tokens, now)
                self._buckets.move_to_end(client_ip)
                while len(self._buckets) > self._max_ips:
                    self._buckets.popitem(last=False)
                return True, 0.0

            retry_after = max(1.0, (1.0 - tokens) / self._rate)
            self._buckets[client_ip] = (tokens, now)
            self._buckets.move_to_end(client_ip)
            return False, retry_after

    def config(self) -> dict[str, float]:
        return {
            "rate_per_sec": self._rate,
            "burst": self._burst,
        }


class MassiveUpstreamClient:
    """HTTP client calling Massive.com primary with automatic Polygon.io fallback."""

    def __init__(
        self,
        api_key: str,
        primary_base: str = DEFAULT_PRIMARY_UPSTREAM,
        fallback_base: str = DEFAULT_FALLBACK_UPSTREAM,
        timeout_seconds: float = DEFAULT_UPSTREAM_TIMEOUT,
    ) -> None:
        self._api_key = api_key.strip()
        self.primary_base = _validate_upstream_base(primary_base, DEFAULT_PRIMARY_UPSTREAM)
        self.fallback_base = _validate_upstream_base(fallback_base, DEFAULT_FALLBACK_UPSTREAM)
        self.timeout_seconds = max(2.0, min(30.0, timeout_seconds))

    @property
    def is_configured(self) -> bool:
        return bool(self._api_key)

    def fetch_json(
        self,
        path: str,
        query: dict[str, str] | None = None,
    ) -> tuple[dict[str, Any], str]:
        if not self.is_configured:
            raise ProxyError(
                HTTPStatus.SERVICE_UNAVAILABLE,
                "upstream_unconfigured",
                "MASSIVE_API_KEY is not configured in server environment.",
            )

        encoded_query = urllib.parse.urlencode(query) if query else ""
        bases = [self.primary_base]
        if self.fallback_base != self.primary_base:
            bases.append(self.fallback_base)

        last_error: ProxyError | None = None
        for idx, base in enumerate(bases):
            url = f"{base}{path}"
            if encoded_query:
                url = f"{url}?{encoded_query}"

            req = urllib.request.Request(
                url=url,
                method="GET",
                headers={
                    "Authorization": f"Bearer {self._api_key}",
                    "Accept": "application/json",
                    "User-Agent": f"{SERVICE_NAME}/{SERVICE_VERSION}",
                },
            )
            try:
                with urllib.request.urlopen(req, timeout=self.timeout_seconds) as resp:
                    raw = resp.read()
                    parsed = json.loads(raw.decode("utf-8"))
                    if not isinstance(parsed, dict):
                        raise ProxyError(
                            HTTPStatus.BAD_GATEWAY,
                            "invalid_upstream_payload",
                            "Upstream returned non-object JSON payload.",
                        )
                    return parsed, urllib.parse.urlparse(base).hostname or base
            except urllib.error.HTTPError as exc:
                status = exc.code
                retry_hdr = exc.headers.get("Retry-After") if exc.headers else None
                retry_after = _safe_int(retry_hdr, 30) if retry_hdr else None

                if status == HTTPStatus.TOO_MANY_REQUESTS:
                    last_error = ProxyError(
                        HTTPStatus.TOO_MANY_REQUESTS,
                        "upstream_rate_limited",
                        "Massive upstream rate limit exceeded. Please retry shortly.",
                        retry_after=retry_after or 30,
                    )
                    # Do not amplify 429 by hitting fallback if primary already rate-limited the key.
                    break
                if status in (HTTPStatus.UNAUTHORIZED, HTTPStatus.FORBIDDEN):
                    last_error = ProxyError(
                        HTTPStatus.BAD_GATEWAY,
                        "upstream_auth_failed",
                        "Upstream authentication failed (verify server MASSIVE_API_KEY).",
                    )
                    # Try fallback once in case key is legacy polygon-scoped.
                    if idx + 1 < len(bases):
                        continue
                    break
                if status == HTTPStatus.NOT_FOUND:
                    last_error = ProxyError(
                        HTTPStatus.NOT_FOUND,
                        "symbol_not_found",
                        "Requested market resource or ticker was not found upstream.",
                    )
                    if idx + 1 < len(bases):
                        continue
                    break
                last_error = ProxyError(
                    HTTPStatus.BAD_GATEWAY,
                    "upstream_http_error",
                    f"Upstream returned HTTP {status}.",
                )
                if idx + 1 < len(bases):
                    LOGGER.warning("Upstream %s returned HTTP %s; trying fallback", base, status)
                    continue
            except urllib.error.URLError:
                last_error = ProxyError(
                    HTTPStatus.GATEWAY_TIMEOUT,
                    "upstream_unreachable",
                    "Failed to reach Massive upstream within timeout.",
                )
                if idx + 1 < len(bases):
                    LOGGER.warning("Upstream %s unreachable; trying fallback", base)
                    continue
            except TimeoutError:
                last_error = ProxyError(
                    HTTPStatus.GATEWAY_TIMEOUT,
                    "upstream_timeout",
                    "Upstream request timed out.",
                )
                if idx + 1 < len(bases):
                    LOGGER.warning("Upstream %s timed out; trying fallback", base)
                    continue
            except (UnicodeDecodeError, json.JSONDecodeError):
                last_error = ProxyError(
                    HTTPStatus.BAD_GATEWAY,
                    "upstream_decode_error",
                    "Upstream returned malformed JSON.",
                )
                if idx + 1 < len(bases):
                    continue

        if last_error is not None:
            raise last_error
        raise ProxyError(HTTPStatus.BAD_GATEWAY, "upstream_failed", "Upstream request failed.")


def _days_to_expiry(expiration_iso: str, today: dt.date) -> int:
    try:
        exp_date = dt.date.fromisoformat(expiration_iso)
    except ValueError:
        return 0
    return max(0, (exp_date - today).days)


def _format_top_contract_label(expiration_iso: str, contract_type: str, strike: float) -> str:
    mmdd = expiration_iso[5:7] + expiration_iso[8:10] if len(expiration_iso) >= 10 else "0000"
    side = "C" if contract_type == "call" else "P"
    if abs(strike - round(strike)) < 0.001:
        strike_str = str(int(round(strike)))
    else:
        strike_str = f"{strike:.2f}".rstrip("0").rstrip(".")
    return f"{mmdd}.{side}.{strike_str}"


def _format_dte_badge(dte: int) -> str:
    if dte <= 0:
        return "0DTE"
    return f"{dte}D out"


def extract_stock_snapshot_price(raw_payload: dict[str, Any]) -> float | None:
    """Extract live underlying spot from Massive /v2/snapshot/locale/us/markets/stocks/tickers/{sym}.

    Priority: ticker.lastTrade.p -> ticker.min.c -> ticker.day.c -> ticker.prevDay.c.
    """
    ticker = raw_payload.get("ticker")
    if not isinstance(ticker, dict):
        return None
    last_trade = ticker.get("lastTrade") if isinstance(ticker.get("lastTrade"), dict) else {}
    minute_bar = ticker.get("min") if isinstance(ticker.get("min"), dict) else {}
    day_bar = ticker.get("day") if isinstance(ticker.get("day"), dict) else {}
    prev_day = ticker.get("prevDay") if isinstance(ticker.get("prevDay"), dict) else {}
    price = _first_positive_float(
        last_trade.get("p"),
        minute_bar.get("c"),
        day_bar.get("c"),
        prev_day.get("c"),
    )
    return price if price > 0.0 else None


def _payload_has_positive_underlying_price(raw_payload: dict[str, Any]) -> bool:
    results = raw_payload.get("results")
    if not isinstance(results, list):
        return False
    for item in results:
        if not isinstance(item, dict):
            continue
        underlying_asset = item.get("underlying_asset")
        if isinstance(underlying_asset, dict):
            price = _safe_optional_float(underlying_asset.get("price"))
            if price is not None and price > 0.0:
                return True
    return False


def clean_options_chain_payload(
    symbol: str,
    raw_payload: dict[str, Any],
    upstream_host: str,
    fallback_underlying_price: float | None = None,
) -> dict[str, Any]:
    """Normalize Massive /v3/snapshot/options/{symbol} response into clean OptionBrief JSON."""
    results = raw_payload.get("results")
    if not isinstance(results, list):
        results = []

    today = dt.datetime.now(dt.timezone.utc).date()
    contracts: list[dict[str, Any]] = []
    underlying_price: float | None = None

    total_volume = 0
    call_volume = 0
    put_volume = 0
    leap_call_volume = 0
    leap_put_volume = 0
    far_dated_volume = 0
    estimated_notional_usd = 0.0
    top_contract_row: dict[str, Any] | None = None
    top_contract_vol = -1

    for item in results:
        if not isinstance(item, dict):
            continue
        details = item.get("details") if isinstance(item.get("details"), dict) else {}
        day = item.get("day") if isinstance(item.get("day"), dict) else {}
        last_quote = item.get("last_quote") if isinstance(item.get("last_quote"), dict) else {}
        last_trade = item.get("last_trade") if isinstance(item.get("last_trade"), dict) else {}
        greeks = item.get("greeks") if isinstance(item.get("greeks"), dict) else {}
        underlying_asset = (
            item.get("underlying_asset") if isinstance(item.get("underlying_asset"), dict) else {}
        )

        contract_ticker = str(details.get("ticker") or item.get("ticker") or "").strip()
        expiration_date = str(details.get("expiration_date") or "").strip()
        contract_type = str(details.get("contract_type") or "").strip().lower()
        if contract_type not in ALLOWED_CONTRACT_TYPES:
            contract_type = "call" if ".C." in contract_ticker or "C0" in contract_ticker else "put"

        strike_price = _safe_float(details.get("strike_price"), 0.0)
        if not contract_ticker or strike_price <= 0.0:
            continue

        bid = max(0.0, _safe_float(last_quote.get("bid"), 0.0))
        ask = max(0.0, _safe_float(last_quote.get("ask"), 0.0))
        quote_mid = _first_positive_float(
            last_quote.get("midpoint"),
            (bid + ask) * 0.5 if (bid > 0 and ask > 0) else None,
        )
        prev_close = _first_positive_float(day.get("previous_close"))
        last_price = _first_positive_float(
            last_trade.get("price"),
            day.get("close"),
            prev_close,
            quote_mid,
        )
        midpoint = _first_positive_float(quote_mid, last_price, prev_close)
        vwap = _first_positive_float(day.get("vwap"), last_price, midpoint)
        volume = max(0, _safe_int(day.get("volume"), 0))
        open_interest = max(0, _safe_int(item.get("open_interest"), 0))
        implied_vol = max(0.0, _safe_float(item.get("implied_volatility"), 0.0))
        raw_break_even = _safe_optional_float(item.get("break_even_price"))
        if raw_break_even is not None and raw_break_even > 0.0:
            break_even = raw_break_even
        else:
            break_even = (
                (strike_price + last_price)
                if contract_type == "call"
                else max(0.0, strike_price - last_price)
            )
        raw_u_price = _safe_optional_float(underlying_asset.get("price"))
        u_price = raw_u_price if (raw_u_price is not None and raw_u_price > 0.0) else None
        if u_price is not None:
            underlying_price = u_price

        delta = _safe_float(greeks.get("delta"), 0.0)
        gamma = _safe_float(greeks.get("gamma"), 0.0)
        theta = _safe_float(greeks.get("theta"), 0.0)
        vega = _safe_float(greeks.get("vega"), 0.0)

        dte = _days_to_expiry(expiration_date, today)
        ref_price = vwap if vwap > 0 else (last_price if last_price > 0 else midpoint)
        notional_usd = volume * ref_price * 100.0

        total_volume += volume
        estimated_notional_usd += notional_usd
        if contract_type == "call":
            call_volume += volume
            if dte >= 84:
                leap_call_volume += volume
        else:
            put_volume += volume
            if dte >= 84:
                leap_put_volume += volume

        if dte >= 28:
            far_dated_volume += volume

        cleaned_contract = {
            "contract_ticker": contract_ticker,
            "underlying": symbol,
            "expiration_date": expiration_date,
            "contract_type": contract_type,
            "strike_price": round(strike_price, 4),
            "dte": dte,
            "bid": round(bid, 4),
            "ask": round(ask, 4),
            "last": round(last_price, 4),
            "midpoint": round(midpoint, 4),
            "volume": volume,
            "open_interest": open_interest,
            "implied_volatility": round(implied_vol, 6),
            "break_even_price": round(break_even, 4),
            "underlying_price": round(u_price, 4) if u_price is not None else 0.0,
            "day_vwap": round(vwap, 4),
            "day_change_percent": round(_safe_float(day.get("change_percent"), 0.0), 4),
            "greeks": {
                "delta": round(delta, 6),
                "gamma": round(gamma, 6),
                "theta": round(theta, 6),
                "vega": round(vega, 6),
            },
        }
        contracts.append(cleaned_contract)

        if volume > top_contract_vol or (
            volume == top_contract_vol
            and top_contract_row is not None
            and open_interest > top_contract_row["open_interest"]
        ):
            top_contract_vol = volume
            top_contract_row = cleaned_contract

    if underlying_price is None or underlying_price <= 0.0:
        fb_spot = _first_positive_float(fallback_underlying_price)
        if fb_spot > 0.0:
            underlying_price = fb_spot

    if underlying_price is not None and underlying_price > 0.0:
        rounded_spot = round(underlying_price, 4)
        for contract in contracts:
            if _safe_float(contract.get("underlying_price"), 0.0) <= 0.0:
                contract["underlying_price"] = rounded_spot

    # Sort descending by volume then open interest so top contracts lead.
    contracts.sort(key=lambda c: (c["volume"], c["open_interest"]), reverse=True)

    cp_ratio = round(call_volume / put_volume, 4) if put_volume > 0 else (round(float(call_volume), 4) if call_volume > 0 else 1.0)
    leap_cp_ratio = (
        round(leap_call_volume / leap_put_volume, 4)
        if leap_put_volume > 0
        else (cp_ratio if leap_call_volume == 0 else round(float(leap_call_volume), 4))
    )
    far_dated_share_pct = round((far_dated_volume / total_volume) * 100.0, 2) if total_volume > 0 else 0.0

    top_label = ""
    top_dte = "0DTE"
    top_side = "call"
    top_strike = 0.0
    if top_contract_row is not None:
        top_label = _format_top_contract_label(
            top_contract_row["expiration_date"],
            top_contract_row["contract_type"],
            top_contract_row["strike_price"],
        )
        top_dte = _format_dte_badge(top_contract_row["dte"])
        top_side = top_contract_row["contract_type"]
        top_strike = top_contract_row["strike_price"]

    return {
        "status": "OK",
        "symbol": symbol,
        "count": len(contracts),
        "underlying_price": round(underlying_price, 4) if underlying_price is not None else 0.0,
        "summary": {
            "total_volume": total_volume,
            "call_volume": call_volume,
            "put_volume": put_volume,
            "cp_ratio": min(cp_ratio, 99.99),
            "leap_cp_ratio": min(leap_cp_ratio, 99.99),
            "estimated_notional_usd": round(estimated_notional_usd, 2),
            "far_dated_share_pct": far_dated_share_pct,
            "top_contract": top_label,
            "top_contract_dte": top_dte,
            "top_contract_side": top_side,
            "top_contract_strike": top_strike,
        },
        "contracts": contracts,
        "upstream": upstream_host,
        "fetched_at": _utc_now_iso(),
    }


def clean_market_status_payload(raw_payload: dict[str, Any], upstream_host: str) -> dict[str, Any]:
    return {
        "status": "OK",
        "market": str(raw_payload.get("market") or "unknown"),
        "serverTime": str(raw_payload.get("serverTime") or _utc_now_iso()),
        "afterHours": bool(raw_payload.get("afterHours", False)),
        "earlyHours": bool(raw_payload.get("earlyHours", False)),
        "overnight": bool(raw_payload.get("overnight", False)),
        "exchanges": raw_payload.get("exchanges") if isinstance(raw_payload.get("exchanges"), dict) else {},
        "indicesGroups": raw_payload.get("indicesGroups") if isinstance(raw_payload.get("indicesGroups"), dict) else {},
        "upstream": upstream_host,
        "fetched_at": _utc_now_iso(),
    }


def clean_stock_aggs_payload(
    symbol: str,
    from_date: str,
    to_date: str,
    multiplier: int,
    timespan: str,
    raw_payload: dict[str, Any],
    upstream_host: str,
) -> dict[str, Any]:
    raw_results = raw_payload.get("results")
    if not isinstance(raw_results, list):
        raw_results = []
    bars: list[dict[str, Any]] = []
    for bar in raw_results:
        if not isinstance(bar, dict):
            continue
        bars.append({
            "t": _safe_int(bar.get("t"), 0),
            "o": round(_safe_float(bar.get("o"), 0.0), 4),
            "h": round(_safe_float(bar.get("h"), 0.0), 4),
            "l": round(_safe_float(bar.get("l"), 0.0), 4),
            "c": round(_safe_float(bar.get("c"), 0.0), 4),
            "v": round(_safe_float(bar.get("v"), 0.0), 2),
            "vw": round(_safe_float(bar.get("vw"), 0.0), 4),
            "n": _safe_int(bar.get("n"), 0),
        })
    return {
        "status": "OK",
        "symbol": symbol,
        "from": from_date,
        "to": to_date,
        "multiplier": multiplier,
        "timespan": timespan,
        "results_count": len(bars),
        "bars": bars,
        "upstream": upstream_host,
        "fetched_at": _utc_now_iso(),
    }


class ProxyAppState:
    """Shared application state injected into the ThreadingHTTPServer."""

    def __init__(self) -> None:
        self.started_at = time.monotonic()
        self.cache = TTLCache(
            max_entries=_safe_int(os.environ.get("CACHE_MAX_ENTRIES"), DEFAULT_CACHE_MAX_ENTRIES)
        )
        self.limiter = TokenBucketLimiter(
            rate_per_sec=_safe_float(os.environ.get("RATE_LIMIT_RPS"), DEFAULT_RATE_LIMIT_RPS),
            burst=_safe_float(os.environ.get("RATE_LIMIT_BURST"), DEFAULT_RATE_LIMIT_BURST),
        )
        self.upstream = MassiveUpstreamClient(
            api_key=os.environ.get("MASSIVE_API_KEY", ""),
            primary_base=os.environ.get("MASSIVE_PRIMARY_BASE_URL", DEFAULT_PRIMARY_UPSTREAM),
            fallback_base=os.environ.get("MASSIVE_FALLBACK_BASE_URL", DEFAULT_FALLBACK_UPSTREAM),
            timeout_seconds=_safe_float(
                os.environ.get("UPSTREAM_TIMEOUT_SECONDS"), DEFAULT_UPSTREAM_TIMEOUT
            ),
        )
        self.client_token = os.environ.get("PROXY_CLIENT_TOKEN", "").strip()
        self.trust_proxy_headers = os.environ.get("TRUST_PROXY_HEADERS", "1").strip() in {
            "1", "true", "TRUE", "yes",
        }
        self.cors_origin = os.environ.get("PROXY_CORS_ORIGIN", "*").strip() or "*"

    def get_market_status(self) -> tuple[dict[str, Any], bool]:
        def _fetch() -> dict[str, Any]:
            raw, host = self.upstream.fetch_json("/v1/marketstatus/now")
            return clean_market_status_payload(raw, host)

        return self.cache.get_or_compute("market-status", TTL_MARKET_STATUS, _fetch)

    def get_stock_spot(self, symbol: str) -> float | None:
        """Best-effort 30s-cached live spot via /v2/snapshot/locale/us/markets/stocks/tickers/{sym}."""
        cache_key = f"stock-spot:{symbol}"
        hit, cached = self.cache.get(cache_key)
        if hit:
            return cached if isinstance(cached, (int, float)) and math.isfinite(cached) and cached > 0.0 else None

        try:
            raw, _ = self.upstream.fetch_json(
                f"/v2/snapshot/locale/us/markets/stocks/tickers/{symbol}"
            )
        except ProxyError as exc:
            LOGGER.debug("Stock snapshot spot lookup failed for %s (%s)", symbol, exc.code)
            if exc.code in {"symbol_not_found", "upstream_auth_failed"}:
                self.cache.set(cache_key, None, TTL_STOCK_SPOT)
            return None

        spot = extract_stock_snapshot_price(raw)
        if spot is not None and spot > 0.0:
            self.cache.set(cache_key, spot, TTL_STOCK_SPOT)
            return spot
        return None

    def get_options_chain(
        self,
        symbol: str,
        limit: int = 250,
        contract_type: str | None = None,
        expiration_date: str | None = None,
        strike_price: float | None = None,
        order: str | None = None,
        sort: str | None = None,
    ) -> tuple[dict[str, Any], bool]:
        query: dict[str, str] = {"limit": str(limit)}
        if contract_type:
            query["contract_type"] = contract_type
        if expiration_date:
            query["expiration_date"] = expiration_date
        if strike_price is not None:
            query["strike_price"] = f"{strike_price:g}"
        if order:
            query["order"] = order
        if sort:
            query["sort"] = sort

        cache_key = f"chain:{symbol}:{urllib.parse.urlencode(sorted(query.items()))}"

        def _fetch() -> dict[str, Any]:
            raw, host = self.upstream.fetch_json(f"/v3/snapshot/options/{symbol}", query=query)
            fallback_spot = (
                None if _payload_has_positive_underlying_price(raw) else self.get_stock_spot(symbol)
            )
            return clean_options_chain_payload(
                symbol,
                raw,
                host,
                fallback_underlying_price=fallback_spot,
            )

        return self.cache.get_or_compute(cache_key, TTL_OPTIONS_CHAIN, _fetch)

    def get_session_summary(self, symbols: list[str]) -> tuple[dict[str, Any], bool]:
        canonical = ",".join(symbols)
        cache_key = f"session-summary:{canonical}"

        def _compute() -> dict[str, Any]:
            per_symbol: dict[str, dict[str, Any]] = {}
            errors: dict[str, str] = {}

            def _worker(sym: str) -> tuple[str, dict[str, Any] | None, str | None]:
                try:
                    payload, _ = self.get_options_chain(sym, limit=250)
                    return sym, payload, None
                except ProxyError as exc:
                    return sym, None, exc.code

            worker_count = max(1, min(SESSION_SUMMARY_WORKERS, len(symbols)))
            with concurrent.futures.ThreadPoolExecutor(max_workers=worker_count) as pool:
                futures = [pool.submit(_worker, sym) for sym in symbols]
                for future in concurrent.futures.as_completed(futures):
                    sym, payload, err_code = future.result()
                    if payload is not None:
                        per_symbol[sym] = payload
                    else:
                        errors[sym] = err_code or "fetch_failed"

            total_volume = 0
            total_call_volume = 0
            total_put_volume = 0
            total_notional_usd = 0.0
            leap_weighted_num = 0.0
            leap_weighted_den = 0.0
            rows: list[dict[str, Any]] = []
            top_contracts: list[dict[str, Any]] = []

            for sym in symbols:
                payload = per_symbol.get(sym)
                if payload is None:
                    continue
                summary = payload.get("summary", {})
                vol = _safe_int(summary.get("total_volume"), 0)
                c_vol = _safe_int(summary.get("call_volume"), 0)
                p_vol = _safe_int(summary.get("put_volume"), 0)
                notional = _safe_float(summary.get("estimated_notional_usd"), 0.0)
                cp_ratio = _safe_float(summary.get("cp_ratio"), 1.0)
                leap_cp = _safe_float(summary.get("leap_cp_ratio"), cp_ratio)

                total_volume += vol
                total_call_volume += c_vol
                total_put_volume += p_vol
                total_notional_usd += notional
                if vol > 0:
                    leap_weighted_num += leap_cp * vol
                    leap_weighted_den += vol

                row = {
                    "symbol": sym,
                    "underlying_price": _safe_float(payload.get("underlying_price"), 0.0),
                    "total_volume": vol,
                    "call_volume": c_vol,
                    "put_volume": p_vol,
                    "cp_ratio": round(cp_ratio, 4),
                    "leap_cp_ratio": round(leap_cp, 4),
                    "estimated_notional_usd": round(notional, 2),
                    "far_dated_share_pct": _safe_float(summary.get("far_dated_share_pct"), 0.0),
                    "top_contract": str(summary.get("top_contract") or ""),
                    "top_contract_dte": str(summary.get("top_contract_dte") or "0DTE"),
                    "top_contract_side": str(summary.get("top_contract_side") or "call"),
                    "top_contract_strike": _safe_float(summary.get("top_contract_strike"), 0.0),
                    "contract_count": _safe_int(payload.get("count"), 0),
                }
                rows.append(row)

                contracts = payload.get("contracts")
                if isinstance(contracts, list) and contracts:
                    lead = contracts[0]
                    top_contracts.append({
                        "symbol": sym,
                        "contract_ticker": lead.get("contract_ticker", ""),
                        "label": row["top_contract"],
                        "dte": row["top_contract_dte"],
                        "side": row["top_contract_side"],
                        "strike": row["top_contract_strike"],
                        "volume": lead.get("volume", 0),
                        "open_interest": lead.get("open_interest", 0),
                        "implied_volatility": lead.get("implied_volatility", 0.0),
                    })

            rows.sort(key=lambda r: r["total_volume"], reverse=True)
            top_contracts.sort(key=lambda c: _safe_int(c.get("volume"), 0), reverse=True)

            overall_cp = (
                round(total_call_volume / total_put_volume, 4)
                if total_put_volume > 0
                else (round(float(total_call_volume), 4) if total_call_volume > 0 else 1.0)
            )
            overall_leap_cp = (
                round(leap_weighted_num / leap_weighted_den, 4)
                if leap_weighted_den > 0
                else overall_cp
            )

            return {
                "status": "OK" if rows else "PARTIAL_OR_EMPTY",
                "requested_symbols": symbols,
                "symbols_succeeded": len(rows),
                "symbols_failed": len(errors),
                "errors": errors,
                "aggregate": {
                    "total_volume": total_volume,
                    "call_volume": total_call_volume,
                    "put_volume": total_put_volume,
                    "total_notional_usd": round(total_notional_usd, 2),
                    "cp_ratio": min(overall_cp, 99.99),
                    "leap_cp_ratio": min(overall_leap_cp, 99.99),
                },
                "symbols": rows,
                "top_contracts": top_contracts[:15],
                "fetched_at": _utc_now_iso(),
            }

        return self.cache.get_or_compute(cache_key, TTL_SESSION_SUMMARY, _compute)

    def get_stock_aggs(
        self,
        symbol: str,
        from_date: str,
        to_date: str,
        multiplier: int = 1,
        timespan: str = "day",
        adjusted: bool = True,
        limit: int = 120,
    ) -> tuple[dict[str, Any], bool]:
        query = {
            "adjusted": "true" if adjusted else "false",
            "sort": "asc",
            "limit": str(limit),
        }
        cache_key = f"aggs:{symbol}:{multiplier}:{timespan}:{from_date}:{to_date}:{adjusted}:{limit}"

        def _fetch() -> dict[str, Any]:
            path = f"/v2/aggs/ticker/{symbol}/range/{multiplier}/{timespan}/{from_date}/{to_date}"
            raw, host = self.upstream.fetch_json(path, query=query)
            return clean_stock_aggs_payload(symbol, from_date, to_date, multiplier, timespan, raw, host)

        return self.cache.get_or_compute(cache_key, TTL_STOCK_AGGS, _fetch)


class OptionBriefHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True

    def __init__(self, server_address: tuple[str, int], state: ProxyAppState) -> None:
        super().__init__(server_address, OptionBriefRequestHandler)
        self.state = state


class OptionBriefRequestHandler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server: OptionBriefHTTPServer  # type: ignore[assignment]

    def log_message(self, format: str, *args: Any) -> None:
        # Structured log that never dumps query strings or auth headers.
        LOGGER.info("%s %s", self._client_ip(), format % args)

    def _client_ip(self) -> str:
        peer_ip = self.client_address[0] if self.client_address else "unknown"
        if self.server.state.trust_proxy_headers and peer_ip in {"127.0.0.1", "::1"}:
            xff = self.headers.get("X-Forwarded-For", "").strip()
            if xff:
                first_hop = xff.split(",")[0].strip()
                if first_hop:
                    return first_hop
            x_real = self.headers.get("X-Real-IP", "").strip()
            if x_real:
                return x_real
        return peer_ip

    def _send_json(
        self,
        status: int,
        payload: dict[str, Any],
        cache_max_age: int = 0,
        extra_headers: dict[str, str] | None = None,
    ) -> None:
        body = json.dumps(payload, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Access-Control-Allow-Origin", self.server.state.cors_origin)
        self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Accept, X-OptionBrief-Token")
        if cache_max_age > 0 and status == HTTPStatus.OK:
            self.send_header("Cache-Control", f"public, max-age={cache_max_age}")
        else:
            self.send_header("Cache-Control", "no-store")
        if extra_headers:
            for k, v in extra_headers.items():
                self.send_header(k, v)
        self.end_headers()
        self.wfile.write(body)

    def _check_optional_client_token(self) -> None:
        expected = self.server.state.client_token
        if not expected:
            return
        provided = self.headers.get("X-OptionBrief-Token", "").strip()
        if not provided or not hmac.compare_digest(provided, expected):
            raise ProxyError(
                HTTPStatus.UNAUTHORIZED,
                "invalid_client_token",
                "Missing or invalid X-OptionBrief-Token header.",
            )

    def _enforce_rate_limit(self) -> None:
        allowed, retry_after = self.server.state.limiter.allow(self._client_ip())
        if not allowed:
            raise ProxyError(
                HTTPStatus.TOO_MANY_REQUESTS,
                "rate_limit_exceeded",
                "Too many requests from this IP. Please retry shortly.",
                retry_after=max(1, int(math.ceil(retry_after))),
            )

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(HTTPStatus.NO_CONTENT)
        self.send_header("Access-Control-Allow-Origin", self.server.state.cors_origin)
        self.send_header("Access-Control-Allow-Methods", "GET, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Accept, X-OptionBrief-Token")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_POST(self) -> None:  # noqa: N802
        self._send_json(
            HTTPStatus.METHOD_NOT_ALLOWED,
            {"status": "ERROR", "code": "method_not_allowed", "message": "Only GET is supported."},
        )

    def do_PUT(self) -> None:  # noqa: N802
        self.do_POST()

    def do_DELETE(self) -> None:  # noqa: N802
        self.do_POST()

    def do_GET(self) -> None:  # noqa: N802
        parsed = urllib.parse.urlsplit(self.path)
        path = parsed.path
        params = urllib.parse.parse_qs(parsed.query, keep_blank_values=False)

        try:
            if path == "/health":
                self._handle_health()
                return

            self._enforce_rate_limit()
            self._check_optional_client_token()

            if path == "/v1/market-status":
                self._handle_market_status()
            elif path.startswith("/v1/options/chain/"):
                raw_symbol = path[len("/v1/options/chain/"):]
                self._handle_options_chain(raw_symbol, params)
            elif path == "/v1/options/session-summary":
                self._handle_session_summary(params)
            elif path.startswith("/v1/stocks/aggs/"):
                raw_symbol = path[len("/v1/stocks/aggs/"):]
                self._handle_stock_aggs(raw_symbol, params)
            else:
                raise ProxyError(
                    HTTPStatus.NOT_FOUND,
                    "route_not_found",
                    "Unknown endpoint.",
                )
        except ProxyError as exc:
            headers = {"Retry-After": str(exc.retry_after)} if exc.retry_after else None
            self._send_json(
                exc.status,
                {
                    "status": "ERROR",
                    "code": exc.code,
                    "message": exc.message,
                },
                extra_headers=headers,
            )
        except Exception:
            LOGGER.exception("Unhandled error while handling %s", path)
            self._send_json(
                HTTPStatus.INTERNAL_SERVER_ERROR,
                {
                    "status": "ERROR",
                    "code": "internal_error",
                    "message": "Unexpected proxy server error.",
                },
            )

    def _handle_health(self) -> None:
        state = self.server.state
        payload = {
            "status": "ok",
            "service": SERVICE_NAME,
            "version": SERVICE_VERSION,
            "upstream_configured": state.upstream.is_configured,
            "primary_upstream": state.upstream.primary_base,
            "fallback_upstream": state.upstream.fallback_base,
            "uptime_seconds": round(time.monotonic() - state.started_at, 2),
            "cache": state.cache.stats(),
            "rate_limit": state.limiter.config(),
            "timestamp": _utc_now_iso(),
        }
        self._send_json(HTTPStatus.OK, payload, cache_max_age=0)

    def _handle_market_status(self) -> None:
        data, from_cache = self.server.state.get_market_status()
        response = dict(data)
        response["cached"] = from_cache
        self._send_json(HTTPStatus.OK, response, cache_max_age=int(TTL_MARKET_STATUS))

    def _handle_options_chain(self, raw_symbol: str, params: dict[str, list[str]]) -> None:
        symbol = validate_symbol(raw_symbol)
        if symbol is None:
            raise ProxyError(
                HTTPStatus.BAD_REQUEST,
                "invalid_symbol",
                "Symbol must match ^[A-Z0-9.\\-]{1,10}$.",
            )

        limit = max(1, min(250, _safe_int(_first_param(params, "limit"), 250)))
        contract_type_raw = (_first_param(params, "contract_type") or "").strip().lower()
        contract_type: str | None = None
        if contract_type_raw:
            if contract_type_raw not in ALLOWED_CONTRACT_TYPES:
                raise ProxyError(
                    HTTPStatus.BAD_REQUEST,
                    "invalid_contract_type",
                    "contract_type must be 'call' or 'put'.",
                )
            contract_type = contract_type_raw

        exp_raw = (_first_param(params, "expiration_date") or "").strip()
        expiration_date: str | None = None
        if exp_raw:
            expiration_date = validate_iso_date(exp_raw)
            if expiration_date is None:
                raise ProxyError(
                    HTTPStatus.BAD_REQUEST,
                    "invalid_expiration_date",
                    "expiration_date must be YYYY-MM-DD.",
                )

        strike_raw = (_first_param(params, "strike_price") or "").strip()
        strike_price: float | None = None
        if strike_raw:
            strike_price = _safe_optional_float(strike_raw)
            if strike_price is None or strike_price <= 0:
                raise ProxyError(
                    HTTPStatus.BAD_REQUEST,
                    "invalid_strike_price",
                    "strike_price must be a positive finite number.",
                )

        order_raw = (_first_param(params, "order") or "").strip().lower()
        order = order_raw if order_raw in ALLOWED_ORDERS else None

        sort_raw = (_first_param(params, "sort") or "").strip()
        sort = sort_raw if sort_raw in ALLOWED_CHAIN_SORTS else None

        data, from_cache = self.server.state.get_options_chain(
            symbol=symbol,
            limit=limit,
            contract_type=contract_type,
            expiration_date=expiration_date,
            strike_price=strike_price,
            order=order,
            sort=sort,
        )
        response = dict(data)
        response["cached"] = from_cache
        self._send_json(HTTPStatus.OK, response, cache_max_age=int(TTL_OPTIONS_CHAIN))

    def _handle_session_summary(self, params: dict[str, list[str]]) -> None:
        raw_symbols = _first_param(params, "symbols")
        symbols: list[str] = []
        seen: set[str] = set()

        if raw_symbols:
            for token in raw_symbols.split(","):
                cleaned = token.strip()
                if not cleaned:
                    continue
                valid = validate_symbol(cleaned)
                if valid is None:
                    raise ProxyError(
                        HTTPStatus.BAD_REQUEST,
                        "invalid_symbol_list",
                        "Each symbol must match ^[A-Z0-9.\\-]{1,10}$.",
                    )
                if valid not in seen:
                    seen.add(valid)
                    symbols.append(valid)
                if len(symbols) > MAX_SESSION_SUMMARY_SYMBOLS:
                    raise ProxyError(
                        HTTPStatus.BAD_REQUEST,
                        "too_many_symbols",
                        f"Maximum {MAX_SESSION_SUMMARY_SYMBOLS} symbols allowed per summary request.",
                    )
        if not symbols:
            symbols = list(DEFAULT_SUMMARY_SYMBOLS)

        data, from_cache = self.server.state.get_session_summary(symbols)
        response = dict(data)
        response["cached"] = from_cache
        self._send_json(HTTPStatus.OK, response, cache_max_age=int(TTL_SESSION_SUMMARY))

    def _handle_stock_aggs(self, raw_symbol: str, params: dict[str, list[str]]) -> None:
        symbol = validate_symbol(raw_symbol)
        if symbol is None:
            raise ProxyError(
                HTTPStatus.BAD_REQUEST,
                "invalid_symbol",
                "Symbol must match ^[A-Z0-9.\\-]{1,10}$.",
            )

        today = dt.datetime.now(dt.timezone.utc).date()
        default_to = today.isoformat()
        default_from = (today - dt.timedelta(days=90)).isoformat()

        from_raw = (_first_param(params, "from") or default_from).strip()
        to_raw = (_first_param(params, "to") or default_to).strip()
        from_date = validate_iso_date(from_raw)
        to_date = validate_iso_date(to_raw)
        if from_date is None or to_date is None or from_date > to_date:
            raise ProxyError(
                HTTPStatus.BAD_REQUEST,
                "invalid_date_range",
                "from and to must be valid YYYY-MM-DD dates with from <= to.",
            )

        multiplier = max(1, min(30, _safe_int(_first_param(params, "multiplier"), 1)))
        timespan = (_first_param(params, "timespan") or "day").strip().lower()
        if timespan not in ALLOWED_TIMESPANS:
            raise ProxyError(
                HTTPStatus.BAD_REQUEST,
                "invalid_timespan",
                "timespan must be one of minute, hour, day, week, month.",
            )

        adjusted_raw = (_first_param(params, "adjusted") or "true").strip().lower()
        adjusted = adjusted_raw not in {"false", "0", "no"}
        limit = max(1, min(5000, _safe_int(_first_param(params, "limit"), 120)))

        data, from_cache = self.server.state.get_stock_aggs(
            symbol=symbol,
            from_date=from_date,
            to_date=to_date,
            multiplier=multiplier,
            timespan=timespan,
            adjusted=adjusted,
            limit=limit,
        )
        response = dict(data)
        response["cached"] = from_cache
        self._send_json(HTTPStatus.OK, response, cache_max_age=int(TTL_STOCK_AGGS))


def _first_param(params: dict[str, list[str]], key: str) -> str | None:
    values = params.get(key)
    if not values:
        return None
    return values[0]


def resolve_listen_address(env: dict[str, str] | None = None) -> tuple[str, int]:
    """Resolve bind host/port supporting OPTIONBRIEF_PROXY_* -> PROXY_* -> defaults."""
    source = os.environ if env is None else env
    host_candidate = (source.get("OPTIONBRIEF_PROXY_HOST") or "").strip()
    if not host_candidate:
        host_candidate = (source.get("PROXY_HOST") or "").strip()
    host = host_candidate or DEFAULT_HOST

    port_raw = (source.get("OPTIONBRIEF_PROXY_PORT") or "").strip()
    if not port_raw:
        port_raw = (source.get("PROXY_PORT") or "").strip()
    port = _safe_int(port_raw, DEFAULT_PORT) if port_raw else DEFAULT_PORT
    if port <= 0 or port > 65535:
        port = DEFAULT_PORT
    return host, port


def run_server() -> int:
    host, port = resolve_listen_address()
    state = ProxyAppState()
    server = OptionBriefHTTPServer((host, port), state)

    def _shutdown_handler(signum: int, _frame: Any) -> None:
        LOGGER.info("Received signal %s; shutting down cleanly.", signum)
        threading.Thread(target=server.shutdown, daemon=True).start()

    signal.signal(signal.SIGTERM, _shutdown_handler)
    signal.signal(signal.SIGINT, _shutdown_handler)

    LOGGER.info(
        "Starting %s v%s on %s:%s (upstream_configured=%s, primary=%s, fallback=%s)",
        SERVICE_NAME,
        SERVICE_VERSION,
        host,
        port,
        state.upstream.is_configured,
        state.upstream.primary_base,
        state.upstream.fallback_base,
    )
    try:
        server.serve_forever(poll_interval=0.5)
    finally:
        server.server_close()
        LOGGER.info("Server stopped.")
    return 0


if __name__ == "__main__":
    sys.exit(run_server())

# OptionBrief（期权简报）隐私政策

**生效日期：** 2026 年 12 月 21 日  
**开发者：** Fang Bao / KZG Studio（Apple Developer Team `M28HS2882B`）  
**Bundle ID：** `com.kzg.optionbrief` · `com.kzg.optionbrief.widget`

## 一、零个人数据收集承诺

OptionBrief（KZG Option House · 期权简报）严格遵循隐私优先与纯本地化原则：

- **无需注册登录：** 使用本应用无需创建账号、登录或提交您的姓名、邮箱、手机号、券商凭证或个人持仓信息。
- **零追踪、零广告：** 应用未集成任何广告 SDK、第三方统计或崩溃遥测 SDK，不收集设备广告标识符（`IDFA`）或任何跨应用追踪信息（`NSPrivacyTracking = false`）。
- **纯端侧本地存储：** 您的语言与明暗主题偏好、自定义观察席位、标的私密笔记、本地阈值提醒规则及行情缓存快照均仅保存在您设备本地标准 `UserDefaults`（`CA92.1`）与沙盒目录中。您可随时在「设置」中一键重置本地偏好，或通过卸载应用彻底清除全部本地数据。

## 二、可选 Massive.com API Key（仅加密存放在系统 Keychain）

本应用内置 576 个交易日历史基线，无需联网或配置密钥即可离线完整使用。若您主动选择开启实时期权链快照：

- **系统级加密钥匙串存储：** 您输入的任何 Massive.com API Key 仅存储在您设备本地的加密 iOS Keychain（`kSecClassGenericPassword`，`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`）中，绝不写入 `UserDefaults`，不写入日志，不上传至 KZG 任何服务器，亦绝不向第三方共享。
- **直连 HTTPS 行情请求：** 在直连模式下，设备仅直接向 `https://api.massive.com`（备用 `https://api.polygon.io`）发起只读 HTTPS 请求以获取公开期权链、聚合数据与市场状态，不附带个人身份信息。您对 Massive.com 密钥的使用同时适用 Massive.com 官方服务条款与隐私政策。
- **可选自建代理模式：** 若您在设置中主动填写个人自建的 HTTPS 中继服务地址，行情请求仅发往您指定的地址。
- **随时一键清除：** 您可随时前往 **设置 -> 数据源** 一键删除已保存的 API Key 或代理地址。

## 三、相册仅写入权限

仅当您在「导出工作室」主动点击 **保存 PNG 至相册** 以保存美股期权日报简表图片时，系统才会请求「仅添加照片」权限（`NSPhotoLibraryAddUsageDescription`）。本应用无法读取、浏览或访问您相册中的既有照片。

## 四、免责声明

OptionBrief 提供的期权市场聚合统计、历史趋势与 Black-Scholes 理论收益可视化仅供信息参考与市场微结构学习研究，不构成任何投资建议、证券经纪或交易执行服务。

## 五、联系我们

如对隐私政策或合规事宜有任何疑问，请联系开发者：  
**电子邮箱：** [baofang4@gmail.com](mailto:baofang4@gmail.com)

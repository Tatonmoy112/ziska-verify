# Chinese (Simplified) drafts for review

The Chinese texts of the app (`lib/l10n/app_zh.arb`), written on 2026-12-01 (final.md §16, §19 N17) as **drafts**: a Chinese reader of the client approves or corrects each one. The app never says 验证 ("verify"): a check is **查验**, and the emailed login code is **代码** (TC-UI-183). Brand names, the email example and serial examples stay as in English. Placeholders such as `{email}` and the plural forms are kept exactly (TC-PROF-021).

The app has 317 texts: 25 went on 2026-12-06 with QR only (the 17 of Serial Stack and the 8 of the typed-serial card; final.md N26), and their rows are marked **Removed**; `scannerUnsupported` is **Changed** to "This phone cannot scan QR codes." ("此手机无法扫描二维码。").

| # | Key | English | Chinese (draft) | Reviewed |
|---|---|---|---|---|
| 1 | `appTitle` | Track & Trace | Track & Trace | |
| 2 | `appSubtitle` | Product Authenticity Check | 产品真伪查验 | |
| 3 | `splashTagline` | Check genuine products instantly | 即时查验正品 | |
| 4 | `brandTagline` | TRACK · TRACE · CHECK | TRACK · TRACE · CHECK | |
| 5 | `loginTitle` | Login to Track & Trace | 登录 Track & Trace | |
| 6 | `loginSubtitle` | Enter your email and password to check products. | 输入您的邮箱和密码以查验产品。 | |
| 7 | `emailLabel` | Email | 邮箱 | |
| 8 | `emailHint` | name@example.com | name@example.com | |
| 9 | `passwordLabel` | Password | 密码 | |
| 10 | `showPassword` | Show Password | 显示密码 | |
| 11 | `hidePassword` | Hide Password | 隐藏密码 | |
| 12 | `forgotPassword` | Forgot Password? | 忘记密码？ | |
| 13 | `loginButton` | Login Securely | 安全登录 | |
| 14 | `noAccountDivider` | NO ACCOUNT? | 没有账户？ | |
| 15 | `noAccountQuestion` | Don't have an account? | 还没有账户？ | |
| 16 | `requestAccessButton` | Sign Up | 注册 | |
| 17 | `authorizedOnly` | Only authorized users can access this system | 仅限授权用户使用本系统 | |
| 18 | `loginFailed` | Email or password is incorrect. | 邮箱或密码不正确。 | |
| 19 | `fieldRequired` | Required | 必填 | |
| 20 | `emailInvalid` | Enter a valid email address | 请输入有效的邮箱地址 | |
| 21 | `verifyCodeTitle` | Check Your Email | 查看您的邮箱 | |
| 22 | `verifyCodeSubtitle` | We sent a 6-digit code to {email}. Enter it to trust this phone. | 我们已向 {email} 发送了一个6位数代码。输入代码以信任此手机。 | |
| 23 | `codeLabel` | Code from the Email | 邮件中的代码 | |
| 24 | `verifyButton` | Continue | 继续 | |
| 25 | `codeWrong` | The code is wrong or has expired. Check the latest email, or send the code again. | 代码错误或已过期。请查看最新邮件，或重新发送代码。 | |
| 26 | `resendCode` | Send the Code Again | 重新发送代码 | |
| 27 | `resendIn` | Send Again in {seconds} s | {seconds} 秒后可重新发送 | |
| 28 | `codeResent` | A new code was sent. | 已发送新代码。 | |
| 29 | `resendLimitReached` | No more codes can be sent. Log in again. | 无法再发送代码。请重新登录。 | |
| 30 | `backToLogin` | Back to Login | 返回登录 | |
| 31 | `changePasswordTitle` | Set a New Password | 设置新密码 | |
| 32 | `changePasswordForcedSubtitle` | Your password was set by someone else. Choose your own password to continue. | 您的密码由他人设置。请设置您自己的密码以继续。 | |
| 33 | `changePasswordSubtitle` | Choose a new password. Your other phones will be logged out. | 请设置新密码。您的其他手机将被登出。 | |
| 34 | `currentPasswordLabel` | Current Password | 当前密码 | |
| 35 | `newPasswordLabel` | New Password | 新密码 | |
| 36 | `confirmPasswordLabel` | Repeat New Password | 再次输入新密码 | |
| 37 | `passwordsDoNotMatch` | The passwords do not match | 两次输入的密码不一致 | |
| 38 | `changePasswordButton` | Save Password | 保存密码 | |
| 39 | `currentPasswordWrong` | The current password is incorrect. | 当前密码不正确。 | |
| 40 | `passwordChanged` | Your password was changed. | 您的密码已更改。 | |
| 41 | `logout` | Log Out | 退出登录 | |
| 42 | `ruleLength` | 8 characters or more | 8个字符或以上 | |
| 43 | `ruleLetter` | a letter | 一个字母 | |
| 44 | `ruleNumber` | a number | 一个数字 | |
| 45 | `ruleNoControl` | no tabs or line breaks | 不含制表符或换行 | |
| 46 | `passwordRuleBroken` | The password does not meet the rules above. | 密码不符合上方的规则。 | **Changed** 2026-12-03: the rules are above the message on every screen (N23) |
| 47 | `forgotTitle` | Forgot Password | 忘记密码 | |
| 48 | `forgotSubtitle` | Enter your email. If it has an account, we will send a 6-digit code. | 输入您的邮箱。如果该邮箱有账户，我们将发送一个6位数代码。 | |
| 49 | `sendCodeButton` | Send Code | 发送代码 | |
| 50 | `forgotSent` | If the address has an account, a code was sent. | 如果该地址有账户，代码已发送。 | |
| 51 | `resetTitle` | Reset Password | 重置密码 | |
| 52 | `resetCodeWrong` | The code is wrong or has expired. Ask for a new code. | 代码错误或已过期。请获取新代码。 | |
| 53 | `resetNewCode` | Send a New Code | 发送新代码 | |
| 54 | `resetSubtitle` | If {email} has an account, a code was sent to it. Enter the code and choose a new password. | 如果 {email} 有账户，代码已发送至该邮箱。请输入代码并设置新密码。 | |
| 55 | `resetButton` | Reset Password | 重置密码 | |
| 56 | `resetDone` | Password changed. Log in with your new password; every phone needs the emailed code at its next login. | 密码已更改。请使用新密码登录；每部手机下次登录时都需要邮件中的代码。 | |
| 57 | `requestAccessTitle` | Sign Up to Track & Trace | 注册 Track & Trace | |
| 58 | `requestAccessSubtitle` | Ask for an account. Your office checks the request and emails you its answer. | 申请账户。您的办公室将审核申请，并通过邮件告知结果。 | |
| 59 | `noPhoneApp` | No phone app found. Call {phone}. | 未找到电话应用。请拨打 {phone}。 | |
| 60 | `noMailApp` | No email app found. Write to {email}. | 未找到邮件应用。请发邮件至 {email}。 | |
| 61 | `welcomeBack` | Welcome back, | 欢迎回来， | |
| 62 | `loadingProfile` | Loading your profile… | 正在加载您的资料… | |
| 63 | `retry` | Try Again | 重试 | |
| 64 | `errorNetwork` | No connection. Check the internet and try again. | 无网络连接。请检查网络后重试。 | |
| 65 | `errorRateLimited` | Too many attempts. Try again in {seconds} s. | 尝试次数过多。请在 {seconds} 秒后重试。 | |
| 66 | `errorPreparing` | The app is being prepared. Try again later. | 应用正在准备中。请稍后再试。 | |
| 67 | `errorUnavailable` | The service is busy. Try again shortly. | 服务繁忙。请稍后再试。 | |
| 68 | `errorNotAvailable` | Not available. | 不可用。 | |
| 69 | `errorGeneral` | Something went wrong. Try again. | 出现错误。请重试。 | |
| 70 | `reference` | Reference: {id} | 参考号：{id} | |
| 71 | `tabVerify` | Check | 查验 | |
| 72 | `tabHistory` | History | 历史 | |
| 73 | `tabProfile` | Profile | 我的 | |
| 74 | `noFeaturesTitle` | No Features Yet | 暂无可用功能 | |
| 75 | `noFeaturesBody` | Your role does not allow any features yet. Contact your office. | 您的角色尚未开通任何功能。请联系您的办公室。 | |
| 76 | `profileTitle` | Profile | 个人资料 | |
| 77 | `organisationLabel` | Organization | 机构 | |
| 78 | `roleLabel` | Role | 角色 | |
| 79 | `permissionsSection` | What You Can Do | 您可以执行的操作 | |
| 80 | `permissionLookup` | Check One Item | 查验单个产品 | |
| 81 | `permissionBulkLookup` | Check Many Items | 查验多个产品 | |
| 82 | `permissionHistory` | Own History | 本人历史记录 | |
| 83 | `permissionReport` | Report Incidents | 报告事件 | |
| 84 | `permissionsNone` | None. Ask your office. | 无。请咨询您的办公室。 | |
| 85 | `accountSection` | Account | 账户 | |
| 86 | `statChecks` | Checks | 查验次数 | |
| 87 | `statsFailed` | Your counts couldn't load. | 无法加载您的统计数据。 | |
| 88 | `changePasswordRow` | Change Password | 修改密码 | |
| 89 | `languageRow` | Language | 语言 | |
| 90 | `languageTitle` | App Language | 应用语言 | |
| 91 | `supportContactRow` | Support Contact | 支持联系方式 | |
| 92 | `supportNotSet` | Not set by your office | 您的办公室尚未设置 | |
| 93 | `appVersionRow` | App Version | 应用版本 | |
| 94 | `appVersionValue` | v{version} · build {build} | v{version} · 构建 {build} | |
| 95 | `logoutConfirmTitle` | Log Out? | 退出登录？ | |
| 96 | `logoutConfirmBody` | This phone stays trusted, so the next login needs no emailed code. | 此手机保持受信任状态，下次登录无需邮件中的代码。 | |
| 97 | `cancel` | Cancel | 取消 | |
| 98 | `verifyItemTitle` | Check Authenticity | 查验真伪 | |
| 99 | `waySerial` | Serial | 序列号 | |
| 100 | `wayHiddenCode` | Hidden Code | 隐藏码 | |
| 101 | `wayQr` | QR Code | 二维码 | |
| 102 | `wayOther` | Other | 其他 | |
| 103 | `serialHint` | Up to {digits} digits | 最多 {digits} 位数字 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 104 | `verifyButtonLookup` | Check | 查验 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 105 | `clear` | Clear | 清除 | |
| 106 | `scanFrameHint` | Place the QR code inside the frame | 请将二维码置于框内 | |
| 107 | `scanLooking` | Looking for a QR code · hold steady | 正在寻找二维码 · 请保持稳定 | |
| 108 | `inputEmpty` | Enter a value first | 请先输入内容 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 109 | `inputWrongSerial` | A serial has digits only, up to {digits} digits. | 序列号仅包含数字，最多 {digits} 位。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 110 | `notProductQr` | This QR code is not a product code of this company. | 此二维码不是本公司的产品码。 | |
| 111 | `formatsFailed` | Could not load the code formats. | 无法加载代码格式。 | |
| 112 | `lookupNetworkError` | Unable to check. Check the connection and try again. | 无法查验。请检查网络后重试。 | |
| 113 | `lookupAnswerLost` | The answer was lost. This check may already be recorded; checking again counts as another check. | 结果丢失。此次查验可能已被记录；再次查验将计为另一次查验。 | |
| 114 | `verifying` | Checking… | 正在查验… | |
| 115 | `toolsTitle` | More | 更多 | |
| 116 | `toolReport` | Report Incident | 报告事件 | |
| 117 | `toolMyReports` | My Reports | 我的报告 | |
| 118 | `scannerPermissionDenied` | Camera access is off. Allow it in Settings to scan QR codes. | 相机权限已关闭。请在设置中允许，以扫描二维码。 | |
| 119 | `scannerUnsupported` | This phone cannot scan QR codes. | 此手机无法扫描二维码。 | **Changed 2026-12-06** (QR only, final.md N26): "Type the serial instead." dropped |
| 120 | `scannerFailed` | The camera could not start. | 相机无法启动。 | |
| 121 | `openSettings` | Open Settings | 打开设置 | |
| 122 | `torch` | Torch | 手电筒 | |
| 123 | `resultTitle` | Check Result | 查验结果 | |
| 124 | `resultValidTitle` | Genuine Product | 正品 | |
| 125 | `referenceNumber` | Reference Number | 参考号 | |
| 126 | `productLabel` | Product | 产品 | |
| 127 | `genericLabel` | Generic Name | 通用名 | |
| 128 | `shortNameLabel` | Short Name | 简称 | |
| 129 | `serialLabel` | Serial | 序列号 | |
| 130 | `codeLabel2` | Hidden Code | 隐藏码 | |
| 131 | `batchLabel` | Batch | 批号 | |
| 132 | `madeLabel` | Made | 生产日期 | |
| 133 | `expiresLabel` | Expires | 有效期至 | |
| 134 | `verifyAnother` | Check Another Item | 查验其他产品 | |
| 135 | `copied` | Copied | 已复制 | |
| 136 | `copyReference` | Copy Reference Number | 复制参考号 | |
| 137 | `removeItem` | Remove | 移除 | |
| 138 | `clearSearch` | Clear the search | 清除搜索 | |
| 139 | `historySearchHint` | Serial or reference | 序列号或参考号 | |
| 140 | `historyFilters` | Filters | 筛选 | |
| 141 | `historyApply` | Apply | 应用 | |
| 142 | `historyReset` | Reset | 重置 | |
| 143 | `historyWay` | Way | 方式 | |
| 144 | `historyDates` | Dates | 日期 | |
| 145 | `historyAny` | Any | 全部 | |
| 146 | `historyPickDates` | Choose Dates | 选择日期 | |
| 147 | `historyEmptyTitle` | No Checks | 暂无查验 | |
| 148 | `historySession` | Session {id} | 会话 {id} | |
| 149 | `historyCheckedBy` | Checked by {name} | 查验人：{name} | |
| 150 | `historyEmptyBody` | No check matches these filters. | 没有符合这些筛选条件的查验。 | |
| 151 | `historyNoChecksYet` | Your checks appear here after your first check. | 完成首次查验后，您的查验将显示在这里。 | |
| 152 | `historySearchRefusedTitle` | Not a Serial or a Reference Number | 不是序列号或参考号 | |
| 153 | `historySearchRefusedBody` | Type a whole serial (digits only) or a whole reference number, such as MA-2026-000123. | 请输入完整的序列号（仅数字）或完整的参考号，例如 MA-2026-000123。 | |
| 154 | `historyAll` | All | 全部 | |
| 155 | `historyToday` | Today | 今天 | |
| 156 | `historyYesterday` | Yesterday | 昨天 | |
| 157 | `historyItemTitle` | Item | 产品 | |
| 158 | `historyTrackingLog` | Tracking Log | 追踪记录 | |
| 159 | `historyCheckCount` | {count, plural, =1{1 check} other{{count} checks}} | {count, plural, =1{1 次查验} other{{count} 次查验}} | |
| 160 | `historyTracking` | Your Checks of Serial {serial} | 您对序列号 {serial} 的查验 | |
| 161 | `pickRetailUser` | Choose a Retail User | 选择零售用户 | |
| 162 | `pickRetailUserHint` | Name or email | 名称或邮箱 | **Shortened** 2026-12-02: one line on a 320 dp phone (N19) |
| 163 | `pickRetailUserEmpty` | No retail user found | 未找到零售用户 | |
| 164 | `reportTitle` | Report Incident | 报告事件 | |
| 165 | `reportWhenNotNeeded` | No report is needed for a warning: a recalled, expired, damaged, or switched-off item is already sent to your office by the lookup. Report what a lookup cannot see, such as a fake-looking label or a torn seal. | 警告无需报告：召回、过期、损坏或停用的产品已由查验发送给您的办公室。请报告查验无法发现的问题，例如疑似伪造的标签或破损的封条。 | |
| 166 | `reportNoteLabel` | What Did You Find? | 您发现了什么？ | |
| 167 | `reportNoteHint` | Describe the problem | 描述问题 | |
| 168 | `reportCheckLabel` | Check | 查验 | |
| 169 | `reportRetailUserLabel` | Retail User | 零售用户 | |
| 170 | `reportChooseRetailUser` | Choose a Retail User | 选择零售用户 | Changed 2026-12-03: "(optional)" on its own line (N19) |
| 171 | `reportChooseCheck` | Link One of Your Checks | 关联一次您的查验 | Changed 2026-12-03: "(optional)" on its own line (N19) |
| 172 | `pickCheck` | Choose a Check | 选择一次查验 | |
| 173 | `reportPhotosLabel` | Photos | 照片 | |
| 174 | `reportPhotosHint` | Up to 3 photos. Location and other details in the photo are removed. | 最多3张照片。照片中的位置等信息将被移除。 | |
| 175 | `reportAddPhoto` | Add Photo | 添加照片 | |
| 176 | `reportCamera` | Take a Photo | 拍照 | |
| 177 | `reportGallery` | Choose from Gallery | 从相册选择 | |
| 178 | `reportFile` | File Report | 提交报告 | |
| 179 | `reportFiled` | Report {id} filed. | 报告 {id} 已提交。 | |
| 180 | `reportPhotoFailedRetry` | Not sent. | 未发送。 | **Changed** 2026-12-03: Send Again is a button at the photo's corner now (N24) |
| 181 | `reportPhotoRefused` | This photo was refused. | 此照片被拒绝。 | |
| 182 | `reportPhotoConflict` | No more photos: the report has 3, or its hour is over. | 无法再添加照片：报告已有3张，或已超过一小时。 | |
| 183 | `reportLeaveTitle` | Photos Not Sent | 照片未发送 | |
| 184 | `reportLeaveBody` | Some photos are still sending or can be sent again. If you leave, they are not sent. | 部分照片仍在发送或可重新发送。如果离开，它们将不会被发送。 | |
| 185 | `reportDiscardTitle` | Leave This Report? | 离开此报告？ | |
| 186 | `reportDiscardBody` | What you entered here is not kept: the note, photos, and choices. | 您在此输入的内容不会保留：备注、照片和选择。 | |
| 187 | `reportStay` | Stay | 留下 | |
| 188 | `reportLeave` | Leave | 离开 | |
| 189 | `reportPhotoSent` | Photo {n} | 照片 {n} | |
| 190 | `reportPhotoTooLarge` | This photo is too large even after shrinking. | 此照片即使压缩后仍然过大。 | |
| 191 | `reportPhotoUnreadable` | This photo could not be read. Try another. | 无法读取此照片。请换一张。 | |
| 192 | `reportPhotoWindowOver` | Photos can be added only within an hour of the report. | 只能在报告提交后一小时内添加照片。 | |
| 193 | `reportDone` | Done | 完成 | |
| 194 | `reportUnconfirmed` | The connection dropped. The report may have been filed: check My reports before filing it again. | 连接中断。报告可能已提交：请先查看“我的报告”，再重新提交。 | |
| 195 | `reportCheckMyReports` | Check My Reports | 查看我的报告 | |
| 196 | `myReportsTitle` | My Reports | 我的报告 | |
| 197 | `myReportsEmpty` | You have not filed any report yet. | 您尚未提交任何报告。 | |
| 198 | `myReportsEmptyBody` | Reports you file appear here. Use New report to file one. | 您提交的报告将显示在这里。使用“新建报告”提交报告。 | |
| 199 | `myReportsPhotos` | {count, plural, =0{No photos} =1{1 photo} other{{count} photos}} | {count, plural, =0{无照片} =1{1 张照片} other{{count} 张照片}} | |
| 200 | `newReport` | New Report | 新建报告 | |
| 201 | `reportFromResult` | Report Incident | 报告事件 | |
| 202 | `pictureTitle` | Product Image | 产品图片 | |
| 203 | `pictureNone` | No picture for this product | 此产品暂无图片 | |
| 204 | `pictureFailed` | The picture could not be loaded | 图片加载失败 | |
| 205 | `pictureOf` | Picture of {name} | {name} 的图片 | |
| 206 | `pictureOpenHint` | Opens the picture full screen | 全屏打开图片 | |
| 207 | `close` | Close | 关闭 | |
| 208 | `detailsProductTitle` | Product Details | 产品详情 | |
| 209 | `enteredTitle` | What You Entered | 您输入的内容 | |
| 210 | `resultRowLabel` | Result | 结果 | |
| 211 | `hintsTitle` | Hints | 提示 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 212 | `hintScanQr` | Scan the QR code instead of typing. | 请扫描二维码，无需手动输入。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 213 | `hintTypeSerial` | Type the serial printed on the pack instead. | 请改为输入包装上印刷的序列号。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 214 | `tryAgainLookup` | Try Again | 重试 | |
| 215 | `contactSupport` | Contact Support | 联系支持 | |
| 216 | `backToVerify` | Back to Check | 返回查验 | |
| 217 | `backToList` | Back to the List | 返回列表 | |
| 218 | `supportEmailSubject` | Item not found: {ref} | 未找到产品：{ref} | |
| 219 | `supportEmailBody` | Reference: {ref}<br>{way}: {value}<br>Checked at: {time} | 参考号：{ref}<br>{way}：{value}<br>查验时间：{time} | |
| 220 | `verifyingTitle` | Checking the Item… | 正在查验产品… | |
| 221 | `verifyingBody` | Checked against the company's records. This usually takes under a second. | 正在与公司记录核对，通常不到一秒。 | |
| 222 | `stepCodeFormat` | Code Format | 代码格式 | |
| 223 | `stepItemRecord` | Item Record | 产品记录 | |
| 224 | `stepDone` | done | 完成 | |
| 225 | `stepWaiting` | waiting | 等待中 | |
| 226 | `accessPending` | Your request was sent. You will get an email when it is answered. | 您的申请已发送。答复后您将收到邮件。 | |
| 227 | `accessWrongCode` | The code is wrong or expired. Request a new code if needed. | 代码错误或已过期。如有需要，请获取新代码。 | |
| 228 | `accessTryLater` | Try again later. Get a new code before you send the request again. | 请稍后再试。再次发送申请前请先获取新代码。 | |
| 229 | `accessRoleUnavailable` | This role is no longer available. Choose another role. | 此角色已不可用。请选择其他角色。 | |
| 230 | `accessNoRoles` | Ask the office for an account. | 请向办公室申请账户。 | |
| 231 | `accessContactOffice` | Contact the Office | 联系办公室 | |
| 232 | `accessName` | Name | 姓名 | |
| 233 | `accessRole` | Role | 角色 | |
| 234 | `accessRoleHint` | Choose a role | 选择角色 | |
| 235 | `accessPassword` | Choose a Password | 设置密码 | |
| 236 | `accessShowPassword` | Show Password | 显示密码 | |
| 237 | `accessHidePassword` | Hide Password | 隐藏密码 | |
| 238 | `accessEmail` | Email | 邮箱 | |
| 239 | `accessCode` | Code from the Email | 邮件中的代码 | |
| 240 | `accessResend` | Send a New Code | 发送新代码 | |
| 241 | `accessSendCode` | Send Code | 发送代码 | |
| 242 | `accessCodeSent` | A code was sent to the address. | 代码已发送至该地址。 | |
| 243 | `accessSubmit` | Sign Up | 注册 | |
| 244 | `scannerModeTitle` | Scanner Mode | 扫描模式 | |
| 245 | `serialStackTitle` | Serial Stack | 序列号批量查验 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 246 | `serialStackHint` | Type or paste up to 50 serials, separated by spaces, commas, or new lines. Repeated serials are checked once. | 输入或粘贴最多50个序列号，用空格、逗号或换行分隔。重复的序列号只查验一次。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 247 | `serialStackLimit` | Enter 1 to 50 different serials. Submit another stack for additional items. | 请输入1至50个不同的序列号。其他产品请另提交一批。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 248 | `serialStackUncertain` | The answer was lost. These checks may already be recorded. Retrying may record them again. | 结果丢失。这些查验可能已被记录。重试可能会再次记录。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 249 | `serialStackNotSent` | No connection. Nothing was sent; send the stack again when you are online. | 无网络连接。未发送任何内容；联网后请重新发送这批序列号。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 250 | `serialStackBadSerial` | Serial {position} ({value}) is not a serial: digits only, up to {digits} digits. | 第 {position} 个（{value}）不是序列号：仅限数字，最多 {digits} 位。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 251 | `serialStackCount` | {count} of 50 serials | {count} / 50 个序列号 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 252 | `serialStackCountRepeats` | {count} of 50 serials · {repeats} repeated, sent once | {count} / 50 个序列号 · {repeats} 个重复，仅发送一次 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 253 | `serialStackRecorded` | These checks were recorded, but their answer could not be shown. See them in History → Sessions. Do not send the same stack again. | 这些查验已被记录，但无法显示结果。请在 历史 → 会话 中查看。请勿再次发送同一批序列号。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 254 | `serialStackRetry` | Send the Same Stack Again | 重新发送同一批 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 255 | `serialStackResendTitle` | Send the Stack Again? | 重新发送这批序列号？ | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 256 | `serialStackResendBody` | The answer was lost, so these serials may already be recorded. Sending them again checks each one again. To look first, open History, then Sessions: a recorded stack shows there with its count. | 结果丢失，这些序列号可能已被记录。再次发送将重新查验每一个。如需先查看，请打开 历史，再打开 会话：已记录的批次会显示其数量。 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 257 | `serialStackResendConfirm` | Send Again | 重新发送 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 258 | `serialStackSubmit` | Check Serials | 查验序列号 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 259 | `serialStackNew` | Start Another Stack | 开始新的一批 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 260 | `serialStackHistory` | View This Session's Checks | 查看本次会话的查验 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 261 | `sessionScanned` | Scanned | 已扫描 | |
| 262 | `sessionLeft` | Remaining | 剩余 | |
| 263 | `sessionScanAgain` | Scan Again | 重新扫描 | |
| 264 | `sessionNoConnection` | No connection, scan again. | 无网络连接，请重新扫描。 | |
| 265 | `sessionBusy` | The service is busy. Nothing was recorded; scan again. | 服务繁忙。未记录任何内容；请重新扫描。 | |
| 266 | `sessionRestarted` | A new session started. | 已开始新的会话。 | |
| 267 | `sessionRenewed` | A new session started: the last one was full, or closed after 15 minutes without a scan. | 已开始新的会话：上一个会话已满，或15分钟内无扫描而关闭。 | |
| 268 | `sessionRenewedHistory` | A new session started: the last one was full, or closed after 15 minutes without a scan. Its products are in History, then Sessions. | 已开始新的会话：上一个会话已满，或15分钟内无扫描而关闭。其产品可在 历史 → 会话 中查看。 | |
| 269 | `sessionsTitle` | Sessions | 会话 | |
| 270 | `sessionsMore` | Load More | 加载更多 | |
| 271 | `sessionsAll` | All | 全部 | |
| 272 | `sessionsOpen` | Open | 进行中 | |
| 273 | `sessionsEnded` | Ended | 已结束 | |
| 274 | `sessionsDates` | Choose Dates | 选择日期 | |
| 275 | `sessionsLastSevenDays` | Showing the last 7 days | 显示最近7天 | |
| 276 | `sessionsEmpty` | No sessions found. | 未找到会话。 | |
| 277 | `historyChecksView` | Checks | 查验 | |
| 278 | `sessionsStarted` | Started | 开始时间 | |
| 279 | `sessionsLastScan` | Last Scan | 最后扫描 | |
| 280 | `sessionChecksTitle` | Session Checks | 会话查验 | |
| 281 | `rateLimitedUnknown` | Too many attempts. Try again later. | 尝试次数过多。请稍后再试。 | |
| 282 | `sessionRowsFailed` | Couldn't load this session's scans. | 无法加载此会话的扫描记录。 | |
| 283 | `reportPhotoSame` | That photo is already on the report. | 该照片已在报告中。 | |
| 284 | `reportUnreadable` | The report was sent, but its answer could not be read. It may have been filed: check My reports before filing it again. | 报告已发送，但无法读取答复。报告可能已提交：请先查看“我的报告”，再重新提交。 | |
| 285 | `reportCheckGone` | The check was not found. Remove it and try again. | 未找到该查验。请移除后重试。 | |
| 286 | `reportRetailUserGone` | This retail user can no longer be named. Choose another, or file without one. | 此零售用户已无法关联。请选择其他用户，或不关联直接提交。 | |
| 287 | `sessionResumedCounts` | Resumed session. The counts show after the next scan. | 已恢复会话。下一次扫描后显示统计。 | |
| 288 | `sessionChecking` | Checking… | 正在查验… | |
| 289 | `sessionCheckingMore` | Checking… {count} more | 正在查验… 还有 {count} 个 | |
| 290 | `sessionFinish` | Finish | 完成 | |
| 291 | `sessionFinishing` | Checking the last scans… | 正在查验最后的扫描… | |
| 292 | `sessionSummaryTitle` | Session Finished | 会话已结束 | |
| 293 | `sessionSummaryCount` | {count, plural, =1{1 product scanned} other{{count} products scanned}} | {count, plural, =1{已扫描 1 个产品} other{已扫描 {count} 个产品}} | |
| 294 | `sessionSummaryShowing` | Showing {shown} of {count} | 显示 {shown} / {count} | |
| 295 | `sessionScanMore` | Scan More | 继续扫描 | |
| 296 | `sessionDone` | Done | 完成 | |
| 297 | `sessionNotChecked` | {count} more scans were not checked. Scan them again. | 还有 {count} 个扫描未查验。请重新扫描。 | |
| 298 | `typeSerialLabel` | Or Type the Serial | 或输入序列号 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 299 | `scanNotReady` | Scanning waits for the code formats. | 扫描需等待代码格式加载。 | |
| 300 | `copyrightNotice` | © {year} Ziska Pharmaceuticals Ltd. All rights reserved. | © {year} Ziska Pharmaceuticals Ltd. 保留所有权利。 | |
| 301 | `appVersionShort` | Version {version} ({build}) | 版本 {version}（{build}） | |
| 302 | `offlineBanner` | No internet connection. Checks need a connection. | 无网络连接。查验需要网络连接。 | |
| 303 | `resultCheckedWhen` | Checked {when} | 查验于 {when} | Changed 2026-12-02: the city on its own line (N19) |
| 304 | `locationUnknown` | Location unknown | 位置未知 | |
| 305 | `consumerCheckTitle` | Consumer Check | 消费者查验 | |
| 306 | `consumerCheckLabel` | Hidden Code Check | 隐藏码查验 | |
| 307 | `consumerChecked` | Checked | 已查验 | |
| 308 | `consumerNotChecked` | Not Checked | 未查验 | |
| 309 | `distributedBy` | Distributed by | 经销商 | |
| 310 | `weChatLabel` | WeChat | 微信 | |
| 311 | `copyWeChat` | Copy WeChat Number | 复制微信号 | |
| 312 | `resultInvalidTitle` | Invalid Product | 无效产品 | |
| 313 | `sessionGenuine` | Genuine | 正品 | |
| 314 | `sessionInvalid` | Invalid | 无效 | |
| 315 | `resultHiddenCodeEnding` | {label} ending {last} | {label} 尾号 {last} | |
| 316 | `accessNameHint` | Your full name | 您的全名 | |
| 317 | `serialStackFieldHint` | 1000001, 1000002, 1000003 | 1000001, 1000002, 1000003 | **Removed 2026-12-06** (QR only, final.md N26: no serial stack, no typed serial): no review needed |
| 318 | `retryIn` | Try Again in {seconds} s | {seconds} 秒后重试 | |
| 319 | `whoCheckedLabel` | Checked By | 查验人 | |
| 320 | `checkedBySemantics` | Checked by {name}, {role} | 查验人 {name}，{role} | |
| 321 | `saveScreenshot` | Save Screenshot | 保存截图 | |
| 322 | `screenshotSaved` | Saved to gallery. | 已保存到相册。 | |
| 323 | `screenshotNoAccess` | Allow access to photos in Settings to save screenshots. | 请在设置中允许访问照片，以保存截图。 | |
| 324 | `screenshotFailed` | Could not save the screenshot. Try again. | 无法保存截图。请重试。 | |
| 325 | `reportCheckLinked` | Linked to this report | 已关联到此报告 | Added 2026-12-03 (N20) |
| 326 | `optionalNote` | (optional) | （可选） | Added 2026-12-03 (N19) |
| 327 | `passwordsMatch` | Passwords match | 密码一致 | Added 2026-12-03 (N23) |
| 328 | `reportPhotoWaiting` | Sent when the report is filed. | 提交报告后发送。 | Added 2026-12-03 (N24) |
| 329 | `reportPhotoQueued` | Waiting to be sent. | 等待发送。 | Added 2026-12-03 (N24) |
| 330 | `reportPhotoSending` | Sending… | 正在发送… | Added 2026-12-03 (N24) |
| 331 | `reportPhotoSentLine` | Sent as photo {n} of the report. | 已作为报告的第 {n} 张照片发送。 | Added 2026-12-03 (N24) |
| 332 | `reportSendAgain` | Send Again | 重新发送 | Added 2026-12-03 (N24) |
| 333 | `reportPhotoCount` | {count} of {max} | {count}/{max} | Added 2026-12-03 (N24) |
| 334 | `myReportsReportTitle` | Report {id} | 报告 {id} | Added 2026-12-06 (N24) |
| 335 | `myReportsCheckLinked` | Check Linked | 已关联查验 | Added 2026-12-06 (N24) |
| 336 | `myReportsPhotosClosed` | Photos cannot be opened in the app. | 照片无法在应用中打开。 | Added 2026-12-06 (N24) |
| 337 | `whatsAppLabel` | WhatsApp | WhatsApp | Added 2026-12-06 (N25) |
| 338 | `openWhatsApp` | Open WhatsApp Chat | 打开 WhatsApp 聊天 | Added 2026-12-06 (N25) |
| 339 | `noWhatsApp` | WhatsApp could not open. The number is {number}. | 无法打开 WhatsApp。号码是 {number}。 | Added 2026-12-06 (N25) |
| 340 | `historyDistributedBy` | Distributed by {name} | 经销商：{name} | Added 2026-12-06 (N25, History) |
| 341 | `reportCameraDenied` | Camera access is off. Allow it in Settings to take a photo. | 相机权限已关闭。请在设置中允许，以拍摄照片。 | Added 2026-12-06 (spec gap 11) |
| 342 | `reportGalleryDenied` | Photo access is off. Allow it in Settings to add a photo. | 照片权限已关闭。请在设置中允许，以添加照片。 | Added 2026-12-06 (spec gap 11) |

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Track & Trace';

  @override
  String get appSubtitle => '产品真伪查验';

  @override
  String get splashTagline => '即时查验正品';

  @override
  String get brandTagline => 'TRACK · TRACE · CHECK';

  @override
  String get loginTitle => '登录 Track & Trace';

  @override
  String get loginSubtitle => '输入您的邮箱和密码以查验产品。';

  @override
  String get emailLabel => '邮箱';

  @override
  String get emailHint => 'name@example.com';

  @override
  String get passwordLabel => '密码';

  @override
  String get showPassword => '显示密码';

  @override
  String get hidePassword => '隐藏密码';

  @override
  String get forgotPassword => '忘记密码？';

  @override
  String get loginButton => '安全登录';

  @override
  String get noAccountDivider => '没有账户？';

  @override
  String get noAccountQuestion => '还没有账户？';

  @override
  String get requestAccessButton => '注册';

  @override
  String get authorizedOnly => '仅限授权用户使用本系统';

  @override
  String get loginFailed => '邮箱或密码不正确。';

  @override
  String get fieldRequired => '必填';

  @override
  String get emailInvalid => '请输入有效的邮箱地址';

  @override
  String get verifyCodeTitle => '查看您的邮箱';

  @override
  String verifyCodeSubtitle(String email) {
    return '我们已向 $email 发送了一个6位数代码。输入代码以信任此手机。';
  }

  @override
  String get codeLabel => '邮件中的代码';

  @override
  String get verifyButton => '继续';

  @override
  String get codeWrong => '代码错误或已过期。请查看最新邮件，或重新发送代码。';

  @override
  String get resendCode => '重新发送代码';

  @override
  String resendIn(int seconds) {
    return '$seconds 秒后可重新发送';
  }

  @override
  String get codeResent => '已发送新代码。';

  @override
  String get resendLimitReached => '无法再发送代码。请重新登录。';

  @override
  String get backToLogin => '返回登录';

  @override
  String get changePasswordTitle => '设置新密码';

  @override
  String get changePasswordForcedSubtitle => '您的密码由他人设置。请设置您自己的密码以继续。';

  @override
  String get changePasswordSubtitle => '请设置新密码。您的其他手机将被登出。';

  @override
  String get currentPasswordLabel => '当前密码';

  @override
  String get newPasswordLabel => '新密码';

  @override
  String get confirmPasswordLabel => '再次输入新密码';

  @override
  String get passwordsDoNotMatch => '两次输入的密码不一致';

  @override
  String get passwordsMatch => '密码一致';

  @override
  String get changePasswordButton => '保存密码';

  @override
  String get currentPasswordWrong => '当前密码不正确。';

  @override
  String get passwordChanged => '您的密码已更改。';

  @override
  String get logout => '退出登录';

  @override
  String get ruleLength => '8个字符或以上';

  @override
  String get ruleLetter => '一个字母';

  @override
  String get ruleNumber => '一个数字';

  @override
  String get ruleNoControl => '不含制表符或换行';

  @override
  String get passwordRuleBroken => '密码不符合上方的规则。';

  @override
  String get forgotTitle => '忘记密码';

  @override
  String get forgotSubtitle => '输入您的邮箱。如果该邮箱有账户，我们将发送一个6位数代码。';

  @override
  String get sendCodeButton => '发送代码';

  @override
  String get forgotSent => '如果该地址有账户，代码已发送。';

  @override
  String get resetTitle => '重置密码';

  @override
  String get resetCodeWrong => '代码错误或已过期。请获取新代码。';

  @override
  String get resetNewCode => '发送新代码';

  @override
  String resetSubtitle(String email) {
    return '如果 $email 有账户，代码已发送至该邮箱。请输入代码并设置新密码。';
  }

  @override
  String get resetButton => '重置密码';

  @override
  String get resetDone => '密码已更改。请使用新密码登录；每部手机下次登录时都需要邮件中的代码。';

  @override
  String get requestAccessTitle => '注册 Track & Trace';

  @override
  String get requestAccessSubtitle => '申请账户。您的办公室将审核申请，并通过邮件告知结果。';

  @override
  String noPhoneApp(String phone) {
    return '未找到电话应用。请拨打 $phone。';
  }

  @override
  String noMailApp(String email) {
    return '未找到邮件应用。请发邮件至 $email。';
  }

  @override
  String get welcomeBack => '欢迎回来，';

  @override
  String get loadingProfile => '正在加载您的资料…';

  @override
  String get retry => '重试';

  @override
  String get errorNetwork => '无网络连接。请检查网络后重试。';

  @override
  String errorRateLimited(int seconds) {
    return '尝试次数过多。请在 $seconds 秒后重试。';
  }

  @override
  String get errorPreparing => '应用正在准备中。请稍后再试。';

  @override
  String get errorUnavailable => '服务繁忙。请稍后再试。';

  @override
  String get errorNotAvailable => '不可用。';

  @override
  String get errorGeneral => '出现错误。请重试。';

  @override
  String reference(String id) {
    return '参考号：$id';
  }

  @override
  String get tabVerify => '查验';

  @override
  String get tabHistory => '历史';

  @override
  String get tabProfile => '我的';

  @override
  String get noFeaturesTitle => '暂无可用功能';

  @override
  String get noFeaturesBody => '您的角色尚未开通任何功能。请联系您的办公室。';

  @override
  String get profileTitle => '个人资料';

  @override
  String get organisationLabel => '机构';

  @override
  String get roleLabel => '角色';

  @override
  String get permissionsSection => '您可以执行的操作';

  @override
  String get permissionLookup => '查验单个产品';

  @override
  String get permissionBulkLookup => '查验多个产品';

  @override
  String get permissionHistory => '本人历史记录';

  @override
  String get permissionReport => '报告事件';

  @override
  String get permissionsNone => '无。请咨询您的办公室。';

  @override
  String get accountSection => '账户';

  @override
  String get statChecks => '查验次数';

  @override
  String get statsFailed => '无法加载您的统计数据。';

  @override
  String get changePasswordRow => '修改密码';

  @override
  String get languageRow => '语言';

  @override
  String get languageTitle => '应用语言';

  @override
  String get supportContactRow => '支持联系方式';

  @override
  String get supportNotSet => '您的办公室尚未设置';

  @override
  String get appVersionRow => '应用版本';

  @override
  String appVersionValue(String version, String build) {
    return 'v$version · 构建 $build';
  }

  @override
  String get logoutConfirmTitle => '退出登录？';

  @override
  String get logoutConfirmBody => '此手机保持受信任状态，下次登录无需邮件中的代码。';

  @override
  String get cancel => '取消';

  @override
  String get verifyItemTitle => '查验真伪';

  @override
  String get waySerial => '序列号';

  @override
  String get wayHiddenCode => '隐藏码';

  @override
  String get wayQr => '二维码';

  @override
  String get wayOther => '其他';

  @override
  String serialHint(int digits) {
    return '最多 $digits 位数字';
  }

  @override
  String get verifyButtonLookup => '查验';

  @override
  String get clear => '清除';

  @override
  String get scanFrameHint => '请将二维码置于框内';

  @override
  String get scanLooking => '正在寻找二维码 · 请保持稳定';

  @override
  String get inputEmpty => '请先输入内容';

  @override
  String inputWrongSerial(int digits) {
    return '序列号仅包含数字，最多 $digits 位。';
  }

  @override
  String get notProductQr => '此二维码不是本公司的产品码。';

  @override
  String get formatsFailed => '无法加载代码格式。';

  @override
  String get lookupNetworkError => '无法查验。请检查网络后重试。';

  @override
  String get lookupAnswerLost => '结果丢失。此次查验可能已被记录；再次查验将计为另一次查验。';

  @override
  String get verifying => '正在查验…';

  @override
  String get toolsTitle => '更多';

  @override
  String get toolReport => '报告事件';

  @override
  String get toolMyReports => '我的报告';

  @override
  String get scannerPermissionDenied => '相机权限已关闭。请在设置中允许，以扫描二维码。';

  @override
  String get scannerUnsupported => '此手机无法扫描二维码。请改为输入序列号。';

  @override
  String get scannerFailed => '相机无法启动。';

  @override
  String get openSettings => '打开设置';

  @override
  String get torch => '手电筒';

  @override
  String get resultTitle => '查验结果';

  @override
  String get whoCheckedLabel => '查验人';

  @override
  String checkedBySemantics(String name, String role) {
    return '查验人 $name，$role';
  }

  @override
  String get saveScreenshot => '保存截图';

  @override
  String get screenshotSaved => '已保存到相册。';

  @override
  String get screenshotNoAccess => '请在设置中允许访问照片，以保存截图。';

  @override
  String get screenshotFailed => '无法保存截图。请重试。';

  @override
  String get resultValidTitle => '正品';

  @override
  String get referenceNumber => '参考号';

  @override
  String get productLabel => '产品';

  @override
  String get genericLabel => '通用名';

  @override
  String get shortNameLabel => '简称';

  @override
  String get serialLabel => '序列号';

  @override
  String get codeLabel2 => '隐藏码';

  @override
  String get batchLabel => '批号';

  @override
  String get madeLabel => '生产日期';

  @override
  String get expiresLabel => '有效期至';

  @override
  String get verifyAnother => '查验其他产品';

  @override
  String get copied => '已复制';

  @override
  String get copyReference => '复制参考号';

  @override
  String get removeItem => '移除';

  @override
  String get clearSearch => '清除搜索';

  @override
  String get historySearchHint => '序列号或参考号';

  @override
  String get historyFilters => '筛选';

  @override
  String get historyApply => '应用';

  @override
  String get historyReset => '重置';

  @override
  String get historyWay => '方式';

  @override
  String get historyDates => '日期';

  @override
  String get historyAny => '全部';

  @override
  String get historyPickDates => '选择日期';

  @override
  String get historyEmptyTitle => '暂无查验';

  @override
  String historySession(String id) {
    return '会话 $id';
  }

  @override
  String historyCheckedBy(String name) {
    return '查验人：$name';
  }

  @override
  String historyDistributedBy(String name) {
    return '经销商：$name';
  }

  @override
  String get historyEmptyBody => '没有符合这些筛选条件的查验。';

  @override
  String get historyNoChecksYet => '完成首次查验后，您的查验将显示在这里。';

  @override
  String get historySearchRefusedTitle => '不是序列号或参考号';

  @override
  String get historySearchRefusedBody =>
      '请输入完整的序列号（仅数字）或完整的参考号，例如 MA-2026-000123。';

  @override
  String get historyAll => '全部';

  @override
  String get historyToday => '今天';

  @override
  String get historyYesterday => '昨天';

  @override
  String get historyItemTitle => '产品';

  @override
  String get historyTrackingLog => '追踪记录';

  @override
  String historyCheckCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 次查验',
      one: '1 次查验',
    );
    return '$_temp0';
  }

  @override
  String historyTracking(String serial) {
    return '您对序列号 $serial 的查验';
  }

  @override
  String get pickRetailUser => '选择零售用户';

  @override
  String get pickRetailUserHint => '名称或邮箱';

  @override
  String get pickRetailUserEmpty => '未找到零售用户';

  @override
  String get reportTitle => '报告事件';

  @override
  String get reportWhenNotNeeded =>
      '警告无需报告：召回、过期、损坏或停用的产品已由查验发送给您的办公室。请报告查验无法发现的问题，例如疑似伪造的标签或破损的封条。';

  @override
  String get reportNoteLabel => '您发现了什么？';

  @override
  String get reportNoteHint => '描述问题';

  @override
  String get reportCheckLabel => '查验';

  @override
  String get reportCheckLinked => '已关联到此报告';

  @override
  String get reportRetailUserLabel => '零售用户';

  @override
  String get reportChooseRetailUser => '选择零售用户';

  @override
  String get reportChooseCheck => '关联一次您的查验';

  @override
  String get optionalNote => '（可选）';

  @override
  String get pickCheck => '选择一次查验';

  @override
  String get reportPhotosLabel => '照片';

  @override
  String get reportPhotosHint => '最多3张照片。照片中的位置等信息将被移除。';

  @override
  String get reportAddPhoto => '添加照片';

  @override
  String get reportCamera => '拍照';

  @override
  String get reportGallery => '从相册选择';

  @override
  String get reportFile => '提交报告';

  @override
  String reportFiled(int id) {
    return '报告 $id 已提交。';
  }

  @override
  String get reportPhotoFailedRetry => '未发送。';

  @override
  String reportPhotoCount(int count, int max) {
    return '$count/$max';
  }

  @override
  String get reportPhotoRefused => '此照片被拒绝。';

  @override
  String get reportPhotoConflict => '无法再添加照片：报告已有3张，或已超过一小时。';

  @override
  String get reportLeaveTitle => '照片未发送';

  @override
  String get reportLeaveBody => '部分照片仍在发送或可重新发送。如果离开，它们将不会被发送。';

  @override
  String get reportDiscardTitle => '离开此报告？';

  @override
  String get reportDiscardBody => '您在此输入的内容不会保留：备注、照片和选择。';

  @override
  String get reportStay => '留下';

  @override
  String get reportLeave => '离开';

  @override
  String reportPhotoSent(int n) {
    return '照片 $n';
  }

  @override
  String get reportPhotoWaiting => '提交报告后发送。';

  @override
  String get reportPhotoQueued => '等待发送。';

  @override
  String get reportPhotoSending => '正在发送…';

  @override
  String reportPhotoSentLine(int n) {
    return '已作为报告的第 $n 张照片发送。';
  }

  @override
  String get reportSendAgain => '重新发送';

  @override
  String get reportPhotoTooLarge => '此照片即使压缩后仍然过大。';

  @override
  String get reportPhotoUnreadable => '无法读取此照片。请换一张。';

  @override
  String get reportCameraDenied => '相机权限已关闭。请在设置中允许，以拍摄照片。';

  @override
  String get reportGalleryDenied => '照片权限已关闭。请在设置中允许，以添加照片。';

  @override
  String get reportPhotoWindowOver => '只能在报告提交后一小时内添加照片。';

  @override
  String get reportDone => '完成';

  @override
  String get reportUnconfirmed => '连接中断。报告可能已提交：请先查看“我的报告”，再重新提交。';

  @override
  String get reportCheckMyReports => '查看我的报告';

  @override
  String get myReportsTitle => '我的报告';

  @override
  String get myReportsEmpty => '您尚未提交任何报告。';

  @override
  String get myReportsEmptyBody => '您提交的报告将显示在这里。使用“新建报告”提交报告。';

  @override
  String myReportsReportTitle(int id) {
    return '报告 $id';
  }

  @override
  String get myReportsCheckLinked => '已关联查验';

  @override
  String get myReportsPhotosClosed => '照片无法在应用中打开。';

  @override
  String myReportsPhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张照片',
      one: '1 张照片',
      zero: '无照片',
    );
    return '$_temp0';
  }

  @override
  String get newReport => '新建报告';

  @override
  String get reportFromResult => '报告事件';

  @override
  String get pictureTitle => '产品图片';

  @override
  String get pictureNone => '此产品暂无图片';

  @override
  String get pictureFailed => '图片加载失败';

  @override
  String pictureOf(String name) {
    return '$name 的图片';
  }

  @override
  String get pictureOpenHint => '全屏打开图片';

  @override
  String get close => '关闭';

  @override
  String get detailsProductTitle => '产品详情';

  @override
  String get enteredTitle => '您输入的内容';

  @override
  String get resultRowLabel => '结果';

  @override
  String get hintsTitle => '提示';

  @override
  String get hintScanQr => '请扫描二维码，无需手动输入。';

  @override
  String get hintTypeSerial => '请改为输入包装上印刷的序列号。';

  @override
  String get tryAgainLookup => '重试';

  @override
  String get contactSupport => '联系支持';

  @override
  String get backToVerify => '返回查验';

  @override
  String get backToList => '返回列表';

  @override
  String supportEmailSubject(String ref) {
    return '未找到产品：$ref';
  }

  @override
  String supportEmailBody(String ref, String way, String value, String time) {
    return '参考号：$ref\n$way：$value\n查验时间：$time';
  }

  @override
  String get verifyingTitle => '正在查验产品…';

  @override
  String get verifyingBody => '正在与公司记录核对，通常不到一秒。';

  @override
  String get stepCodeFormat => '代码格式';

  @override
  String get stepItemRecord => '产品记录';

  @override
  String get stepDone => '完成';

  @override
  String get stepWaiting => '等待中';

  @override
  String get accessPending => '您的申请已发送。答复后您将收到邮件。';

  @override
  String get accessWrongCode => '代码错误或已过期。如有需要，请获取新代码。';

  @override
  String get accessTryLater => '请稍后再试。再次发送申请前请先获取新代码。';

  @override
  String get accessRoleUnavailable => '此角色已不可用。请选择其他角色。';

  @override
  String get accessNoRoles => '请向办公室申请账户。';

  @override
  String get accessContactOffice => '联系办公室';

  @override
  String get accessName => '姓名';

  @override
  String get accessRole => '角色';

  @override
  String get accessRoleHint => '选择角色';

  @override
  String get accessPassword => '设置密码';

  @override
  String get accessShowPassword => '显示密码';

  @override
  String get accessHidePassword => '隐藏密码';

  @override
  String get accessEmail => '邮箱';

  @override
  String get accessCode => '邮件中的代码';

  @override
  String get accessResend => '发送新代码';

  @override
  String get accessSendCode => '发送代码';

  @override
  String get accessCodeSent => '代码已发送至该地址。';

  @override
  String get accessSubmit => '注册';

  @override
  String get scannerModeTitle => '扫描模式';

  @override
  String get serialStackTitle => '序列号批量查验';

  @override
  String get serialStackHint => '输入或粘贴最多50个序列号，用空格、逗号或换行分隔。重复的序列号只查验一次。';

  @override
  String get serialStackLimit => '请输入1至50个不同的序列号。其他产品请另提交一批。';

  @override
  String get serialStackUncertain => '结果丢失。这些查验可能已被记录。重试可能会再次记录。';

  @override
  String get serialStackNotSent => '无网络连接。未发送任何内容；联网后请重新发送这批序列号。';

  @override
  String serialStackBadSerial(int position, String value, int digits) {
    return '第 $position 个（$value）不是序列号：仅限数字，最多 $digits 位。';
  }

  @override
  String serialStackCount(int count) {
    return '$count / 50 个序列号';
  }

  @override
  String serialStackCountRepeats(int count, int repeats) {
    return '$count / 50 个序列号 · $repeats 个重复，仅发送一次';
  }

  @override
  String get serialStackRecorded =>
      '这些查验已被记录，但无法显示结果。请在 历史 → 会话 中查看。请勿再次发送同一批序列号。';

  @override
  String get serialStackRetry => '重新发送同一批';

  @override
  String get serialStackResendTitle => '重新发送这批序列号？';

  @override
  String get serialStackResendBody =>
      '结果丢失，这些序列号可能已被记录。再次发送将重新查验每一个。如需先查看，请打开 历史，再打开 会话：已记录的批次会显示其数量。';

  @override
  String get serialStackResendConfirm => '重新发送';

  @override
  String get serialStackSubmit => '查验序列号';

  @override
  String get serialStackNew => '开始新的一批';

  @override
  String get serialStackHistory => '查看本次会话的查验';

  @override
  String get sessionScanned => '已扫描';

  @override
  String get sessionLeft => '剩余';

  @override
  String get sessionScanAgain => '重新扫描';

  @override
  String get sessionNoConnection => '无网络连接，请重新扫描。';

  @override
  String get sessionBusy => '服务繁忙。未记录任何内容；请重新扫描。';

  @override
  String get sessionRestarted => '已开始新的会话。';

  @override
  String get sessionRenewed => '已开始新的会话：上一个会话已满，或15分钟内无扫描而关闭。';

  @override
  String get sessionRenewedHistory =>
      '已开始新的会话：上一个会话已满，或15分钟内无扫描而关闭。其产品可在 历史 → 会话 中查看。';

  @override
  String get sessionsTitle => '会话';

  @override
  String get sessionsMore => '加载更多';

  @override
  String get sessionsAll => '全部';

  @override
  String get sessionsOpen => '进行中';

  @override
  String get sessionsEnded => '已结束';

  @override
  String get sessionsDates => '选择日期';

  @override
  String get sessionsLastSevenDays => '显示最近7天';

  @override
  String get sessionsEmpty => '未找到会话。';

  @override
  String get historyChecksView => '查验';

  @override
  String get sessionsStarted => '开始时间';

  @override
  String get sessionsLastScan => '最后扫描';

  @override
  String get sessionChecksTitle => '会话查验';

  @override
  String get rateLimitedUnknown => '尝试次数过多。请稍后再试。';

  @override
  String get sessionRowsFailed => '无法加载此会话的扫描记录。';

  @override
  String get reportPhotoSame => '该照片已在报告中。';

  @override
  String get reportUnreadable => '报告已发送，但无法读取答复。报告可能已提交：请先查看“我的报告”，再重新提交。';

  @override
  String get reportCheckGone => '未找到该查验。请移除后重试。';

  @override
  String get reportRetailUserGone => '此零售用户已无法关联。请选择其他用户，或不关联直接提交。';

  @override
  String get sessionResumedCounts => '已恢复会话。下一次扫描后显示统计。';

  @override
  String get sessionChecking => '正在查验…';

  @override
  String sessionCheckingMore(int count) {
    return '正在查验… 还有 $count 个';
  }

  @override
  String get sessionFinish => '完成';

  @override
  String get sessionFinishing => '正在查验最后的扫描…';

  @override
  String get sessionSummaryTitle => '会话已结束';

  @override
  String sessionSummaryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已扫描 $count 个产品',
      one: '已扫描 1 个产品',
    );
    return '$_temp0';
  }

  @override
  String sessionSummaryShowing(int shown, int count) {
    return '显示 $shown / $count';
  }

  @override
  String get sessionScanMore => '继续扫描';

  @override
  String get sessionDone => '完成';

  @override
  String sessionNotChecked(int count) {
    return '还有 $count 个扫描未查验。请重新扫描。';
  }

  @override
  String get typeSerialLabel => '或输入序列号';

  @override
  String get scanNotReady => '扫描需等待代码格式加载。';

  @override
  String copyrightNotice(String year) {
    return '© $year Ziska Pharmaceuticals Ltd. 保留所有权利。';
  }

  @override
  String appVersionShort(String version, String build) {
    return '版本 $version（$build）';
  }

  @override
  String get offlineBanner => '无网络连接。查验需要网络连接。';

  @override
  String resultCheckedWhen(String when) {
    return '查验于 $when';
  }

  @override
  String get locationUnknown => '位置未知';

  @override
  String get consumerCheckTitle => '消费者查验';

  @override
  String get consumerCheckLabel => '隐藏码查验';

  @override
  String get consumerChecked => '已查验';

  @override
  String get consumerNotChecked => '未查验';

  @override
  String get distributedBy => '经销商';

  @override
  String get weChatLabel => '微信';

  @override
  String get copyWeChat => '复制微信号';

  @override
  String get whatsAppLabel => 'WhatsApp';

  @override
  String get openWhatsApp => '打开 WhatsApp 聊天';

  @override
  String noWhatsApp(String number) {
    return '无法打开 WhatsApp。号码是 $number。';
  }

  @override
  String get resultInvalidTitle => '无效产品';

  @override
  String get sessionGenuine => '正品';

  @override
  String get sessionInvalid => '无效';

  @override
  String resultHiddenCodeEnding(String label, String last) {
    return '$label 尾号 $last';
  }

  @override
  String get accessNameHint => '您的全名';

  @override
  String get serialStackFieldHint => '1000001, 1000002, 1000003';

  @override
  String retryIn(int seconds) {
    return '$seconds 秒后重试';
  }
}

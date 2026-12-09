// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '基督教诗歌集';

  @override
  String get navBooks => '诗歌集';

  @override
  String get navSearch => '搜索';

  @override
  String get navFavorites => '收藏';

  @override
  String get navSetlists => '歌单';

  @override
  String get navMore => '更多';

  @override
  String get fabSuggest => '找诗歌';

  @override
  String get settingsTooltip => '设置';

  @override
  String get cancel => '取消';

  @override
  String get create => '创建';

  @override
  String get delete => '删除';

  @override
  String get retry => '重试';

  @override
  String get save => '保存';

  @override
  String get close => '关闭';

  @override
  String get all => '全部';

  @override
  String get system => '跟随系统';

  @override
  String get booksTitle => '诗歌集';

  @override
  String get searchHint => '歌名、歌词、编号或主题…';

  @override
  String get booksOpenError => '无法打开诗歌集';

  @override
  String get booksEmptyTitle => '未找到诗歌集';

  @override
  String get booksEmptySubtitle => '请更新或重新安装应用。';

  @override
  String get booksIntro => '选择一本诗歌集——歌词可离线使用。';

  @override
  String songsCount(int count) {
    return '$count 首诗歌';
  }

  @override
  String get languageRu => '俄语';

  @override
  String get languageUk => '乌克兰语';

  @override
  String get languageRo => '罗马尼亚语';

  @override
  String get languageOs => '奥塞梯语';

  @override
  String get recentlyOpened => '最近打开';

  @override
  String get recentEmpty => '您打开过的诗歌会显示在这里。';

  @override
  String get recentTitle => '最近打开';

  @override
  String get clearRecent => '清除历史';

  @override
  String get clearRecentBody => '删除最近打开的诗歌列表？';

  @override
  String get clearRecentDone => '历史已清除';

  @override
  String get clearRecentEmpty => '历史记录已经是空的';

  @override
  String get collectionFallback => '诗歌集';

  @override
  String bookSubtitle(String prefix, int count) {
    return '$prefix · $count 首诗歌';
  }

  @override
  String get libraryOpenError => '无法打开诗歌集';

  @override
  String get libraryEmptyTitle => '未找到诗歌';

  @override
  String get libraryEmptySubtitle => '请清除主题筛选或向目录添加诗歌。';

  @override
  String get searchTitle => '搜索';

  @override
  String get searchSemanticHint => '这首诗歌讲什么？例如：困难中的盼望';

  @override
  String get searchByMeaning => '按意义';

  @override
  String searchStats(int count, String ms) {
    return '$count · $ms 毫秒';
  }

  @override
  String get searchEngineOnnx => '语义搜索（rubert-tiny2）';

  @override
  String get searchEngineTfidf => '混合：词语 + TF-IDF';

  @override
  String get searchEngineLexical => '词语搜索';

  @override
  String get searchFailed => '搜索失败';

  @override
  String get searchEmptyTitle => '按词语或意义搜索';

  @override
  String get searchEmptySubtitle =>
      '“宽恕”、“复活节”、“心中的平安”、hope、grace、希望，或诗歌编号。\n搜索完全离线运行。';

  @override
  String get searchNoResults => '没有找到结果';

  @override
  String get searchNoResultsSubtitle => '请尝试其他词语，或关闭语义搜索。';

  @override
  String get favoritesTitle => '收藏';

  @override
  String get favoritesReadError => '读取收藏失败';

  @override
  String get favoritesEmptyTitle => '还没有收藏';

  @override
  String get favoritesEmptySubtitle => '点击诗歌旁的星标——它们会出现在这里并可离线使用。';

  @override
  String get openBooks => '打开诗歌集';

  @override
  String get setlistsTitle => '我的歌单';

  @override
  String get setlistsReadError => '读取歌单失败';

  @override
  String get setlistsEmptyTitle => '还没有歌单';

  @override
  String get setlistsEmptySubtitle => '为聚会编排诗歌顺序：在诗歌页面添加，或在这里创建歌单。';

  @override
  String get createSetlist => '创建歌单';

  @override
  String get newSetlist => '新建歌单';

  @override
  String get setlistNameHint => '例如：复活节聚会';

  @override
  String get setlistNameHintShort => '例如：主日聚会';

  @override
  String get copySetlist => '复制列表';

  @override
  String get setlistCopied => '列表已复制到剪贴板';

  @override
  String get deleteSetlistTitle => '删除歌单？';

  @override
  String deleteSetlistBody(String title) {
    return '“$title”将从设备中删除。诗歌仍保留在目录中。';
  }

  @override
  String get setlistReadError => '读取歌单失败';

  @override
  String get setlistEmptyTitle => '歌单是空的';

  @override
  String get setlistEmptySubtitle => '打开诗歌并点击“添加到歌单”。';

  @override
  String get setlistFallback => '歌单';

  @override
  String setlistAddTitle(String title) {
    return '添加“$title”';
  }

  @override
  String get alreadyInSetlist => '这首诗歌已在歌单中';

  @override
  String get addToSetlist => '添加到歌单';

  @override
  String setlistSongs(int count) {
    return '$count 首诗歌';
  }

  @override
  String get moreTitle => '更多';

  @override
  String get appearance => '外观';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get languageSection => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageRussian => 'Русский';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageChinese => '中文';

  @override
  String get languageHint => '界面、诗歌集名称和歌词。切换语言时歌词也会随之切换。';

  @override
  String get serverSection => '服务器';

  @override
  String get serverDescription => '应用可离线使用。服务器仅用于同步收藏和歌单，以及向编辑提交内容。';

  @override
  String get apiAddress => 'API 地址';

  @override
  String connectedAs(String id) {
    return '已连接 · $id';
  }

  @override
  String get notConnected => '未连接';

  @override
  String lastSync(String value) {
    return '同步：$value';
  }

  @override
  String get connect => '连接';

  @override
  String get sync => '同步';

  @override
  String get serverConnected => '服务器已连接。';

  @override
  String get syncDone => '完成。';

  @override
  String get serverUrlRequired => '请输入服务器地址';

  @override
  String get serverUrlFirst => '请先输入服务器地址';

  @override
  String connectFailed(String error) {
    return '连接失败：$error';
  }

  @override
  String syncFailed(String error) {
    return '同步错误：$error';
  }

  @override
  String get mySubmissions => '我的提交';

  @override
  String get noActiveSubmissions => '没有进行中的提交';

  @override
  String queuedSubmissions(int count) {
    return '队列中：$count';
  }

  @override
  String get localQueue => '本地队列';

  @override
  String get proposeSong => '推荐诗歌';

  @override
  String get proposeSubtitle => '歌词或翻译——编辑会审核';

  @override
  String get contentSection => '内容';

  @override
  String get statBooks => '诗歌集';

  @override
  String get statSongs => '诗歌';

  @override
  String get statStanzas => '诗节';

  @override
  String get statTags => '主题';

  @override
  String get statFavorites => '收藏';

  @override
  String get aboutTitle => '关于';

  @override
  String get aboutBody =>
      '应用无需网络即可使用：歌词、搜索、收藏和歌单都保存在设备上。语义搜索在本地运行（ONNX rubert-tiny2，失败时回退到 TF-IDF），不会向网络发送数据。';

  @override
  String get versionLabel => '版本';

  @override
  String get schemaLabel => '数据架构';

  @override
  String get formatLabel => '格式';

  @override
  String get formatValue => '内容包 + 本地数据库';

  @override
  String get updatesSection => '更新';

  @override
  String get checkUpdates => '检查更新';

  @override
  String get checkingUpdates => '正在检查…';

  @override
  String get upToDate => '您已是最新版本';

  @override
  String updateAvailable(String version) {
    return '有新版本 $version';
  }

  @override
  String updateAvailableBody(String version) {
    return '版本 $version 可能包含新诗歌、乐谱和修复。';
  }

  @override
  String get openRelease => '打开发布页面';

  @override
  String updateCheckFailed(String error) {
    return '检查更新失败：$error';
  }

  @override
  String updateBanner(String version) {
    return '有可用更新 $version';
  }

  @override
  String get later => '稍后';

  @override
  String get view => '查看';

  @override
  String get notesSection => '乐谱';

  @override
  String notesBundled(int count) {
    return '内置乐谱：$count 首';
  }

  @override
  String get notesPacksHint => '乐谱可作为独立包下载，以减小应用体积。';

  @override
  String notesForBook(String book) {
    return '《$book》的乐谱';
  }

  @override
  String get downloadNotes => '下载诗歌集乐谱';

  @override
  String get notesUnavailable => '乐谱尚未发布';

  @override
  String get notesUnavailableBody => '编辑部尚未为这本诗歌集准备乐谱包。歌词和搜索仍可离线使用。';

  @override
  String get notesDownloading => '正在下载乐谱…';

  @override
  String notesReady(int count) {
    return '可用乐谱：$count';
  }

  @override
  String notesDownloadError(String error) {
    return '下载乐谱失败：$error';
  }

  @override
  String get notesManage => '管理乐谱';

  @override
  String get songOpenError => '无法打开诗歌';

  @override
  String get songNotFound => '未找到诗歌';

  @override
  String get songNotFoundSubtitle => '目录可能已更新。请返回列表。';

  @override
  String get favoriteTooltip => '收藏';

  @override
  String get hideChords => '隐藏和弦';

  @override
  String get showChords => '显示和弦';

  @override
  String get openSheet => '打开乐谱';

  @override
  String get stageMode => '舞台模式';

  @override
  String get exitStageMode => '退出舞台模式';

  @override
  String get sharePdf => '分享 PDF';

  @override
  String get shareText => '分享歌词';

  @override
  String get copyLink => '复制链接';

  @override
  String get linkCopied => '链接已复制';

  @override
  String get biggerText => '增大文字';

  @override
  String get smallerText => '缩小文字';

  @override
  String get resetSize => '重置字号';

  @override
  String keyPicker(String key) {
    return '调性：$key';
  }

  @override
  String tempoBpm(int tempo) {
    return '$tempo bpm';
  }

  @override
  String revertKey(String key) {
    return '恢复 $key';
  }

  @override
  String get notesChip => '乐谱';

  @override
  String get refrain => '副歌';

  @override
  String notesSheetTitle(String title) {
    return '乐谱 · $title';
  }

  @override
  String get sheetOpenError => '无法打开乐谱';

  @override
  String pdfError(String error) {
    return '无法生成 PDF：$error';
  }

  @override
  String shareError(String error) {
    return '分享失败：$error';
  }

  @override
  String get songNotes => '诗歌笔记';

  @override
  String get songNotesHint => '例如：第二段轻声唱，吉他前奏…';

  @override
  String get songNotesSaved => '笔记已保存';

  @override
  String get performed => '记录演唱';

  @override
  String get performanceSaved => '演唱已记录';

  @override
  String get performanceHistory => '演唱历史';

  @override
  String get noPerformances => '还没有演唱记录。';

  @override
  String performanceEntry(String date, String key, int tempo) {
    return '$date · $key · $tempo bpm';
  }

  @override
  String get keyOverride => '自定义调性';

  @override
  String get tempoOverride => '自定义速度';

  @override
  String get resetOverrides => '重置诗歌设置';

  @override
  String get autoscroll => '自动滚动';

  @override
  String get autoscrollStart => '开始自动滚动';

  @override
  String get autoscrollStop => '停止自动滚动';

  @override
  String get autoscrollSpeed => '滚动速度';

  @override
  String get stageKeepAwake => '保持屏幕常亮';

  @override
  String get stageFullscreen => '全屏';

  @override
  String get publishSetlist => '分享歌单';

  @override
  String get setlistShared => '歌单已在分享菜单中打开';

  @override
  String audioUnavailable(String error) {
    return '音频不可用：$error';
  }

  @override
  String get listen => '播放';

  @override
  String get pause => '暂停';

  @override
  String get audioSpeed => '速度';

  @override
  String get submissionsTitle => '我的提交';

  @override
  String get syncTooltip => '同步';

  @override
  String get propose => '推荐';

  @override
  String get serverNotConnectedBanner => '服务器未连接：提交会保存在设备上，连接后将在“更多”中发送。';

  @override
  String get configure => '设置';

  @override
  String get submissionsReadError => '无法读取提交';

  @override
  String get noSubmissionsTitle => '还没有提交';

  @override
  String get noSubmissionsSubtitle => '推荐一首诗歌或翻译——编辑会审核并发布到目录。';

  @override
  String get proposeSongCta => '推荐诗歌';

  @override
  String submissionSyncFailed(String error) {
    return '同步失败：$error';
  }

  @override
  String get syncing => '正在同步…';

  @override
  String get typeSongText => '歌词';

  @override
  String get typeTranslation => '翻译';

  @override
  String get typeSheet => '乐谱';

  @override
  String get typeAudio => '音频';

  @override
  String get statusApproved => '已发布';

  @override
  String get statusRejected => '已拒绝';

  @override
  String get statusChanges => '需要修改';

  @override
  String get statusPending => '审核中';

  @override
  String get statusQueued => '排队中';

  @override
  String editorComment(String comment) {
    return '编辑评论：$comment';
  }

  @override
  String get newSubmission => '新提交';

  @override
  String get submissionAuthorizedHint => '点击“发送”后，提交将发送给编辑。';

  @override
  String get submissionOfflineHint => '服务器未连接：提交会保存在设备上，连接后将在“更多”中发送。';

  @override
  String get songTitleLabel => '诗歌名称';

  @override
  String get songTitleHint => '例如：何等恩友';

  @override
  String get songTitleRequired => '请输入名称';

  @override
  String get keyLabel => '调性';

  @override
  String get tagsLabel => '主题';

  @override
  String get tagsHint => '赞美、复活、祷告';

  @override
  String get tagsHelper => '用逗号分隔——有助于搜索';

  @override
  String get lyricsLabel => '歌词';

  @override
  String get lyricsHint => '用空行分隔各段。';

  @override
  String get lyricsRequired => '请输入歌词';

  @override
  String get publishingNote => '只发布经过审核的内容。如果歌词不是您的原创，请注明作者和来源。';

  @override
  String get saving => '正在保存…';

  @override
  String get send => '发送';

  @override
  String get needStanza => '请至少添加一段歌词。';

  @override
  String get submitted => '提交已发送审核。';

  @override
  String get savedOffline => '提交已保存，将在下次同步时发送。';

  @override
  String savedSyncFailed(String error) {
    return '提交已保存，但同步失败：$error';
  }

  @override
  String saveFailed(String error) {
    return '无法保存提交：$error';
  }

  @override
  String get updateNow => '更新';

  @override
  String get notes => '乐谱';

  @override
  String get settings => '设置';

  @override
  String get syncNothing => '一切已同步。';

  @override
  String syncResult(String parts) {
    return '已同步：$parts。';
  }

  @override
  String syncFavoritesUp(int count) {
    return '收藏 ↑$count';
  }

  @override
  String syncFavoritesDown(int count) {
    return '收藏 ↓$count';
  }

  @override
  String syncSetlistsUp(int count) {
    return '歌单 ↑$count';
  }

  @override
  String syncSetlistsDown(int count) {
    return '歌单 ↓$count';
  }

  @override
  String syncSubmissionsUp(int count) {
    return '提交 ↑$count';
  }

  @override
  String get serverNoToken => '服务器未返回令牌';

  @override
  String get authRequired => '需要登录';

  @override
  String get preferencesSaved => '歌曲设置已保存';

  @override
  String get openNotes => '打开乐谱';

  @override
  String notesCount(int count) {
    return '乐谱 · $count';
  }

  @override
  String stageSpeed(String value) {
    return '速度：$value';
  }

  @override
  String get performanceMark => '记录一次演唱';

  @override
  String get noteEditorTitle => '个人笔记';

  @override
  String get noteEditorHint => '歌词、和弦、备注…';

  @override
  String get shareSong => '分享歌词';

  @override
  String get saveSongSettings => '保存调性与速度';

  @override
  String get chordsLabel => '和弦';

  @override
  String get offlineVersion => '离线版';

  @override
  String get machineTranslation => '机器翻译';
}

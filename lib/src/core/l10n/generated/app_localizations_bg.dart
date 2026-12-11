// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bulgarian (`bg`).
class AppLocalizationsBg extends AppLocalizations {
  AppLocalizationsBg([String locale = 'bg']) : super(locale);

  @override
  String get stairLandingPart => 'Площадка';

  @override
  String get stairPerimeterHint =>
      'Посочи външния ръб. Избери рамо или площадка.';

  @override
  String get stairPerimeterPickEndpoint => 'Посочи края на сегмента.';

  @override
  String get stairRejectSegment => 'Отхвърли сегмента';

  @override
  String get stairCustom => 'Свободна';

  @override
  String get stairSetupTitle => 'Свободна стълба';

  @override
  String get stairSetupConfirm => 'Потвърди';

  @override
  String get stairCustomLayout => 'Форма на стълбището';

  @override
  String get stairEditLayout => 'Редактирай форма';

  @override
  String get stairFlight => 'Рамо';

  @override
  String get stairCell => 'Клетка';

  @override
  String stairFlightNumber(int number) {
    return 'Рамо $number';
  }

  @override
  String stairLandingNumber(int number) {
    return 'Площадка $number';
  }

  @override
  String get stairPickStart =>
      'Посочи начало на рамото; след площадка избери изходния ѝ ръб.';

  @override
  String get stairPickEnd =>
      'Посочи край на рамото. Дължината следва общия простъп.';

  @override
  String get stairDrawCell =>
      'Очертай светлия контур на клетката и го затвори.';

  @override
  String get stairDrawLanding =>
      'Очертай площадката, включително двата ръба за свързване.';

  @override
  String get stairEditHint => 'Избери част.';

  @override
  String get stairEditHelp =>
      'Влачи ръкохватките, докосни за точен размер; задръж връх за премахване.';

  @override
  String get stairInsertVertex => 'Добави връх';

  @override
  String get stairLayoutClearanceError =>
      'Площадката има тесен проход между рамената.';

  @override
  String get stairCloseContour => 'Затвори контур';

  @override
  String get stairContour => 'Контур';

  @override
  String get stairRun => 'Дължина';

  @override
  String get stairDirection => 'Посока';

  @override
  String get stairLockRun => 'Фиксирана дължина';

  @override
  String get stairLockCount => 'Фиксиран брой';

  @override
  String get stairLockGoing => 'Фиксиран простъп';

  @override
  String get stairAcceptFit => 'Приеми вписването';

  @override
  String get stairFitProposal =>
      'Прегледай предложения простъп и брой стъпала преди приемане.';

  @override
  String get stairLayoutPolygonError =>
      'Контурът трябва да е затворен, без пресичащи се ръбове.';

  @override
  String get stairLayoutConnectionError =>
      'Свържи цялата ширина на рамото с ръб на площадката.';

  @override
  String get stairLayoutCellError => 'Тази част излиза извън клетката.';

  @override
  String get stairLayoutLengthError =>
      'Фиксираните дължини не допускат общ простъп. Коригирай дължина или отключи параметър.';

  @override
  String get stairLayoutTotalError =>
      'Рамената не съответстват на фиксирания общ брой стъпала.';

  @override
  String get stairLayoutCollisionError => 'Площадка застъпва съседното рамо.';

  @override
  String stairSuggestedRun(String length) {
    return 'Съвместима дължина: $length';
  }

  @override
  String get stairHeadroomModelHelp =>
      'Проверява моделираните плочи, отворите им и горните части на стълбището. Останалите препятствия изискват преглед.';

  @override
  String get architectWallAxisSpacing => 'Между осите';

  @override
  String get architectWallAxisRadius => 'Радиус по ос';

  @override
  String get architectWallAxisSetback => 'Отстъп по ос';

  @override
  String get architectWallOperationAxisHelp =>
      'Командите за стени използват осите на ядрата независимо от водещата линия за чертане. Светлите размери се измерват между готовите лица.';

  @override
  String get architectWallAngleLocked => 'Заключен ъгъл';

  @override
  String get architectWallAngleFree => 'Свободен ъгъл';

  @override
  String get architectWallAngleUnlockHelp =>
      'Отключете ъгъла за малка странична корекция на края. Местенето на цялата стена остава достъпно.';

  @override
  String get architectWallAngleLockHelp =>
      'Заключете текущия ъгъл за удължаване или скъсяване без завъртане. Местенето на цялата стена остава достъпно.';

  @override
  String get appTitle => 'KoToViewer';

  @override
  String get language => 'Език';

  @override
  String get selectLanguage => 'Избор на език';

  @override
  String get systemDefault => 'Системен по подразбиране';

  @override
  String get cancel => 'Отказ';

  @override
  String get back => 'Назад';

  @override
  String get close => 'Затвори';

  @override
  String get ok => 'ОК';

  @override
  String get save => 'Запази';

  @override
  String get search => 'Търсене';

  @override
  String get share => 'Сподели';

  @override
  String get copy => 'Копирай';

  @override
  String get copied => 'Копирано';

  @override
  String get clear => 'Изчисти';

  @override
  String get error => 'Грешка';

  @override
  String get toggleTheme => 'Смяна на тема';

  @override
  String get about => 'Относно';

  @override
  String get supportDeveloper => 'Подкрепи разработчика';

  @override
  String get coordinateSettings => 'Координатни системи';

  @override
  String get homeBannerTitle => 'Отвори чертежи, 3D модели и документи';

  @override
  String get browseFiles => 'Преглед на файлове';

  @override
  String get recentFiles => 'Скорошни';

  @override
  String get customFolder => 'Папка';

  @override
  String get addFolder => 'Добави папка';

  @override
  String get noFilesFound => 'Няма намерени файлове';

  @override
  String get searchFilesHint => 'Търсене на файлове...';

  @override
  String get sortBy => 'Сортиране по';

  @override
  String get sortByDate => 'Дата на промяна';

  @override
  String get sortByName => 'Име на файл';

  @override
  String get categories => 'Категории';

  @override
  String get categoryAll => 'Всички';

  @override
  String get categoryCad2d => '2D CAD';

  @override
  String get categoryCad3d => '3D Модели';

  @override
  String get categoryPcb => 'PCB Платки';

  @override
  String get categoryRoutes => 'Маршрути';

  @override
  String get recentlyOpenedSubtitle => 'Последно отваряни файлове';

  @override
  String get categoryDocuments => 'Документи';

  @override
  String get categoryMedical => 'Медицински (DICOM)';

  @override
  String get categoryImages => 'Снимки';

  @override
  String get categoryVideo => 'Видео';

  @override
  String get loadingFile => 'Зареждане на файл...';

  @override
  String get loadingPdf => 'Зареждане на PDF документ...';

  @override
  String get loadingPresentation => 'Зареждане на презентация...';

  @override
  String get loadingCad => 'Зареждане на CAD чертеж...';

  @override
  String get convertingDwg => 'Отваряне на DWG...';

  @override
  String get loadingWordDoc => 'Зареждане на Word документ...';

  @override
  String get loadingSpreadsheet => 'Зареждане на електронна таблица...';

  @override
  String get loading3dModel => 'Зареждане на 3D модел...';

  @override
  String get loadingEbook => 'Зареждане на електронна книга...';

  @override
  String get loadingEbookFb2 => 'Зареждане на книга (FB2)...';

  @override
  String get loadingComic => 'Зареждане на комикс...';

  @override
  String get loadingDicom => 'Зареждане на DICOM изследване...';

  @override
  String get statusPreparingPages => 'Подготовка и анализ на страниците...';

  @override
  String get statusScanningSeries =>
      'Сканиране на серии, срезове и метаданни...';

  @override
  String get statusTriangulatingMesh =>
      'Триангулация и изграждане на полигонална мрежа...';

  @override
  String get statusIndexingWorksheet =>
      'Индексиране на работни листове, клетки и формули...';

  @override
  String get statusDecodingEbook =>
      'Декодиране на текст, глави и съдържание...';

  @override
  String get statusAnalyzingCad =>
      'Анализиране на CAD слоеве, блокове и геометрия...';

  @override
  String get statusParsingWord =>
      'Парсиране на страници, форматиране и таблици...';

  @override
  String get statusOpeningFile => 'Отваряне на файл...';

  @override
  String get statusExtractingStructure => 'Разархивиране на структурата...';

  @override
  String statusExtractingPage(int current, int total) {
    return 'Разархивиране на страница $current от $total...';
  }

  @override
  String get statusFinalizingPages => 'Финализиране на страниците...';

  @override
  String get statusIndexingPages => 'Индексиране на страниците...';

  @override
  String statusReadingFile(String sizeMb) {
    return 'Четене на файл ($sizeMb MB)...';
  }

  @override
  String get fitWidth => 'По ширината';

  @override
  String get fitPage => 'Цяла страница';

  @override
  String get fitHeight => 'По височината';

  @override
  String get jumpToPage => 'Към страница';

  @override
  String get firstPage => 'Първа страница';

  @override
  String get lastPage => 'Последна страница';

  @override
  String get previousPage => 'Предишна страница';

  @override
  String get nextPage => 'Следваща страница';

  @override
  String pageIndicator(int current, int total) {
    return 'Страница $current от $total';
  }

  @override
  String enterPageNumber(int total) {
    return 'Въведете номер на страница (1 - $total)';
  }

  @override
  String get zoomIn => 'Увеличи';

  @override
  String get zoomOut => 'Намали';

  @override
  String get resetZoom => 'Възстанови мащаба';

  @override
  String get rotate => 'Завърти';

  @override
  String get reflowMode => 'Режим на четене (Reflow)';

  @override
  String get outline => 'Съдържание';

  @override
  String get thumbnails => 'Миниатюри';

  @override
  String get layers => 'Слоеве';

  @override
  String get displaySettings => 'Настройки на изгледа';

  @override
  String get coordinateSystem => 'Координатна система';

  @override
  String get exportDxf => 'Експорт в DXF';

  @override
  String get measure => 'Измерване';

  @override
  String get annotations => 'Анотации';

  @override
  String get wireframe => 'Каркасен модел (Wireframe)';

  @override
  String get shaded => 'Оцветен модел (Shaded)';

  @override
  String get resetView => 'Възстанови изгледа';

  @override
  String get rasterPreview => 'Вграден преглед (Растерен)';

  @override
  String get previewOnly => 'Само преглед';

  @override
  String get encoding => 'Кодировка';

  @override
  String get wrapLines => 'Пренасяне на редове';

  @override
  String get fontSize => 'Размер на шрифт';

  @override
  String get lineSpacing => 'Междуредие';

  @override
  String get fontFamily => 'Шрифт';

  @override
  String get theme => 'Тема';

  @override
  String get tableOfContents => 'Съдържание на книгата';

  @override
  String get sheet => 'Лист';

  @override
  String get columns => 'Колони';

  @override
  String get rows => 'Редове';

  @override
  String get windowLevel => 'Прозорец / Ниво';

  @override
  String get invert => 'Инвертиране';

  @override
  String get panZoom => 'Преместване / Мащаб';

  @override
  String resumedAtPage(int page, int total) {
    return 'Възобновено от страница $page от $total';
  }

  @override
  String get fileNotFoundOrInaccessible =>
      'Файлът не е намерен или няма достъп до него.';

  @override
  String get comicRar5NotSupported =>
      'Този CBR файл е компресиран в RAR5 формат, който не се поддържа от вградения архив декомпресор. Моля, преобразувайте комикса в .cbz (ZIP) за пълна съвместимост.';

  @override
  String get comicRarNotSupported =>
      'Този CBR файл използва RAR компресия, която не се поддържа от вградения декомпресор. Моля, преобразувайте архива в .cbz (ZIP) формат.';

  @override
  String get comicArchiveCorrupted =>
      'Архивът на комикса е повреден или нечетлив.';

  @override
  String get comicAutoplay => 'Автоматично прелистване';

  @override
  String get comicAutoplayStart => 'Старт на автоматично прелистване';

  @override
  String get comicAutoplayPause => 'Пауза на прелистването';

  @override
  String get comicAutoplayResume => 'Възобнови прелистването';

  @override
  String get comicAutoplayStop => 'Спри автоматичното прелистване';

  @override
  String get comicAutoplaySettings => 'Настройки за автоматично прелистване';

  @override
  String get comicAutoplayPageDuration => 'Време на страница';

  @override
  String get comicAutoplayScrollSpeed => 'Скорост на Webtoon скролване';

  @override
  String comicAutoplaySeconds(int seconds) {
    return '$seconds сек.';
  }

  @override
  String comicAutoplaySpeedPx(int speed) {
    return '$speed px/сек.';
  }

  @override
  String get comicAutoplayLoop => 'Повторение от началото';

  @override
  String get comicAutoplayPauseOnZoom => 'Пауза при мащабиране';

  @override
  String get comicAutoplayEndReached => 'Достигнат е краят на комикса.';

  @override
  String get comicAutoplayPausedForZoom => 'Пауза (Мащабирано)';

  @override
  String unsupportedFileFormat(String name) {
    return 'Неподдържан файлов формат: $name';
  }

  @override
  String get convertingDwgTitle => 'Конвертиране на DWG...';

  @override
  String get convertingDwgMessage => 'Конвертиране на DWG към DXF за преглед';

  @override
  String get convertingPresentationTitle => 'Конвертиране на презентация...';

  @override
  String get convertingPresentationMessage =>
      'Конвертиране на презентация към PDF за преглед';

  @override
  String errorLoadingSpreadsheet(String error) {
    return 'Грешка при зареждане на Excel файл: $error';
  }

  @override
  String errorLoadingMarkdown(String error) {
    return 'Грешка при зареждане на markdown: $error';
  }

  @override
  String errorReadingWordDocument(String error) {
    return 'Грешка при четене на Word документ: $error';
  }

  @override
  String errorReadingTextFile(String error) {
    return 'Грешка при четене на текстов файл: $error';
  }

  @override
  String get resumedReadingPosition => 'Възобновена позиция на четене';

  @override
  String get woffNotSupported =>
      'Прегледът на WOFF/WOFF2 не се поддържа. Моля, първо конвертирайте в TTF или OTF.';

  @override
  String errorLoading3dModel(String error) {
    return 'Грешка при зареждане на 3D модел: $error';
  }

  @override
  String get failedToParse3dMesh => 'Неуспешно разчитане на 3D геометрията.';

  @override
  String get retry => 'Опитай отново';

  @override
  String get bimStoreysAndCategories => 'BIM етажи и категории';

  @override
  String get properties3d => '3D Свойства';

  @override
  String get dragMode => 'Преместване (Drag)';

  @override
  String get orbitMode => 'Завъртане (Orbit)';

  @override
  String get dragModelTooltip => 'Влачене / преместване на модела';

  @override
  String get rotateModelTooltip => 'Завъртане на модела';

  @override
  String get dragModeActive => 'Режим преместване (активен)';

  @override
  String get flyMode => 'Летене (Walk / Fly)';

  @override
  String get flyModeTooltip => 'Свободно летене и оглед (BIMx / ArchiCAD)';

  @override
  String get flyModeActive => 'Режим летене (BIMx Walk / Fly)';

  @override
  String errorLoadingDxf(String error) {
    return 'Грешка при отваряне на DXF файл: $error';
  }

  @override
  String errorLoadingCad(String error) {
    return 'Грешка при отваряне на чертеж: $error';
  }

  @override
  String failedToSaveDxf(String error) {
    return 'Грешка при запис на DXF: $error';
  }

  @override
  String savedDxf(String name) {
    return 'Записан DXF: $name';
  }

  @override
  String errorImportingDxf(String error) {
    return 'Грешка при импортиране на DXF: $error';
  }

  @override
  String importedDxfSuccess(int count, String name) {
    return 'Успешно импортирани $count обекта от $name';
  }

  @override
  String get fitScreen => 'Побиране в екрана';

  @override
  String printPreviewUnavailable(String error) {
    return 'Прегледът за печат е недостъпен: $error';
  }

  @override
  String errorReadingHpgl(String error) {
    return 'Грешка при четене на HPGL плотерен файл: $error';
  }

  @override
  String errorReadingPcb(String error) {
    return 'Грешка при четене на платка (PCB): $error';
  }

  @override
  String errorReadingCdr(String error) {
    return 'Грешка при четене на CorelDRAW файл: $error';
  }

  @override
  String couldNotExportPng(String error) {
    return 'Неуспешен експорт на PNG: $error';
  }

  @override
  String printError(String error) {
    return 'Грешка при печат: $error';
  }

  @override
  String errorReadingEps(String error) {
    return 'Грешка при четене на EPS файл: $error';
  }

  @override
  String errorLoadingSvg(String error) {
    return 'Грешка при зареждане на SVG: $error';
  }

  @override
  String errorLoadingRoute(String error) {
    return 'Грешка при зареждане на маршрут: $error';
  }

  @override
  String centeredOnWaypoint(String name) {
    return 'Центрирано върху: $name';
  }

  @override
  String dicomParseError(String error) {
    return 'Грешка при анализ на DICOM: $error';
  }

  @override
  String errorLoadingDicom(String error) {
    return 'Грешка при зареждане на DICOM изследване: $error';
  }

  @override
  String get dicomReferenceLines => 'Референтни линии';

  @override
  String get dicomLayout => 'Разпределение';

  @override
  String errorLoadingEbook(String error) {
    return 'Грешка при зареждане на електронна книга: $error';
  }

  @override
  String get couldNotDecodePsd =>
      'Неуспешно декодиране на PSD композитно изображение.';

  @override
  String errorPickingFolder(String error) {
    return 'Грешка при избор на папка: $error';
  }

  @override
  String get pleaseSelectSupportedFile =>
      'Моля, изберете поддържан CAD, PCB, 3D, векторен или текстов файл.';

  @override
  String couldNotOpenFilePicker(String error) {
    return 'Неуспешно отваряне на диалога за избор на файл: $error';
  }

  @override
  String errorSharingFile(String error) {
    return 'Грешка при споделяне на файл: $error';
  }

  @override
  String get singlePageModeTooltip =>
      'Режим единична страница (Докоснете за непрекъснат)';

  @override
  String get continuousModeTooltip =>
      'Непрекъснат режим (Докоснете за единична страница)';

  @override
  String get singlePageLabel => 'Единична страница';

  @override
  String get continuousLabel => 'Непрекъснато';

  @override
  String get viewMode => 'Режим на преглед:';

  @override
  String get singlePageSwipe => 'Единична страница (Плъзгане)';

  @override
  String get continuousScroll => 'Непрекъснато превъртане';

  @override
  String archiveFilesCount(int count) {
    return 'Файлове в архива ($count)';
  }

  @override
  String get openArchiveFile => 'Отвори';

  @override
  String get unsupportedArchiveFormat =>
      'Не се поддържа директен преглед за този файлов формат.';

  @override
  String extractingFile(String name) {
    return 'Отваряне на $name...';
  }

  @override
  String get videoViewerTitle => 'Видео плейър';

  @override
  String get videoLoopOn => 'Повторението е включено';

  @override
  String get videoLoopOff => 'Повторението е изключено';

  @override
  String get presentationMode => 'Старт на презентацията';

  @override
  String get nextProjectItem => 'Следващ файл';

  @override
  String get prevProjectItem => 'Предишен файл';

  @override
  String get projectOverview => 'Файлове в проекта';

  @override
  String get uploadViaWifi => 'Качване през Wi-Fi';

  @override
  String get receiveFiles => 'Получаване на файлове';

  @override
  String get receiveFilesSubtitle => 'Качване от браузър през локалната мрежа';

  @override
  String get receivedFiles => 'Получени файлове';

  @override
  String get openFile => 'Отвори';

  @override
  String get hideFromPresentation => 'Скрий от презентацията';

  @override
  String get includeInPresentation => 'Включи в презентацията';

  @override
  String get hiddenInPresentation => 'Скрит';

  @override
  String fileHiddenNotification(String name) {
    return '\"$name\" е скрит от презентацията';
  }

  @override
  String fileIncludedNotification(String name) {
    return '\"$name\" е включен в презентацията';
  }

  @override
  String get unhideAllFiles => 'Включи всички файлове';

  @override
  String get allFilesIncludedNotification =>
      'Всички файлове са включени в презентацията';

  @override
  String hiddenFilesFilter(int count) {
    return 'Скрити ($count)';
  }

  @override
  String get allFilesHiddenWarning =>
      'Всички файлове са скрити от презентацията. Моля, включете поне един файл.';

  @override
  String get fileSkippedInPresentation => 'Пропуснат от презентацията';

  @override
  String get checkForUpdates => 'Проверка за нова версия';

  @override
  String get checkingForUpdates => 'Проверка за нова версия...';

  @override
  String get updateAvailableTitle => 'Налична е нова версия';

  @override
  String get updateAvailableMessage =>
      'Налична е нова версия на KoToViewer в Google Play.';

  @override
  String get updateNow => 'Актуализиране';

  @override
  String get updateDownloadedSnackbar =>
      'Новата версия е изтеглена. Рестартирайте приложението, за да я приложите.';

  @override
  String get restartToUpdate => 'Рестартиране';

  @override
  String get appUpToDate => 'Използвате най-новата версия на KoToViewer.';

  @override
  String get updateCheckFailed =>
      'Неуспешна проверка за нова версия през Google Play.';

  @override
  String get openPlayStore => 'Отвори Google Play';

  @override
  String get debugTestingNote =>
      'При дебъг / локален билд, Google Play обновяването изисква инсталация през Play Store (Вътрешен тестов канал или Internal App Sharing).';

  @override
  String get simulateUpdate => 'Симулирай обновяване (Дебъг)';

  @override
  String get localAppFolder => 'Качени файлове';

  @override
  String get localAppFolderSubtitle => 'Папка в паметта на приложението';

  @override
  String get deleteFileTitle => 'Изтриване на файл';

  @override
  String deleteFileConfirm(String name) {
    return 'Сигурни ли сте, че искате да изтриете \"$name\" от паметта на приложението?';
  }

  @override
  String get delete => 'Изтрий';

  @override
  String get fileDeleted => 'Файлът беше изтрит';

  @override
  String get removeFromRecent => 'Премахни от скорошни';

  @override
  String get pdfFormFilling => 'Попълване на формуляр';

  @override
  String pdfFormFieldsCount(int count) {
    return '$count полета';
  }

  @override
  String get pdfNoFormFields =>
      'Този документ не съдържа интерактивни формулярни полета.';

  @override
  String get pdfFormSaved => 'Формулярът беше успешно запазен!';

  @override
  String get pdfFormFlatten => 'Заключи формуляра след запис (Flatten)';

  @override
  String get pdfFormFlattenTooltip =>
      'Стойностите ще станат статичен текст и формулярът няма да може да се редактира.';

  @override
  String get pdfFormSaveAsCopy => 'Запази като нов файл...';

  @override
  String get pdfFormSaveOverwrite => 'Запази';

  @override
  String get pdfDigitalCertificates => 'Цифрови сертификати и подписи';

  @override
  String get pdfNoDigitalCertificates =>
      'Този документ не съдържа цифров сертификат или вграден електронен подпис.';

  @override
  String get pdfSignedBy => 'Подписано от:';

  @override
  String get pdfIssuer => 'Издател (CA):';

  @override
  String get pdfSignDate => 'Дата на подписване:';

  @override
  String get pdfValidFrom => 'Валиден от:';

  @override
  String get pdfValidTo => 'Валиден до:';

  @override
  String get pdfSignatureValid => 'Валиден сертификат';

  @override
  String get pdfSignatureExpired => 'Изтекъл сертификат';

  @override
  String get pdfCheckExternalCert => 'Провери външен сертификатен файл';

  @override
  String get fullscreen => 'Цял екран';

  @override
  String get exitFullscreen => 'Изход от цял екран';

  @override
  String get lockRotation => 'Заключване на завъртането';

  @override
  String get unlockRotation => 'Отключване на завъртането';

  @override
  String get rotationLocked => 'Завъртането на екрана е заключено';

  @override
  String get rotationUnlocked => 'Автоматичното завъртане е възстановено';

  @override
  String get dwgMemoryLimitError =>
      'Чертежът съдържа твърде много вътрешни обекти и изисква повече оперативна памет от наличната на това устройство. Препоръчваме да го конвертирате в DXF на компютър или да го изчистите с командата PURGE в CAD софтуер.';

  @override
  String dwgConversionFailed(String error) {
    return 'Грешка при конвертиране на DWG файл: $error';
  }

  @override
  String get structuralDesignerBim => 'Конструктивен Модел (BIM)';

  @override
  String get showBimOverlay => 'Покажи BIM елементи';

  @override
  String get hideBimOverlay => 'Скрий BIM елементи';

  @override
  String get structuralDesigner => 'Конструктивен Модел';

  @override
  String get structural3dView => '3D Конструкция';

  @override
  String get snapEnabledTooltip => 'Прилепване (Snap): Включено';

  @override
  String get snapDisabledTooltip => 'Прилепване (Snap): Изключено';

  @override
  String get orthoEnabledTooltip => 'Ортогоналност (Ortho): Включена';

  @override
  String get orthoDisabledTooltip => 'Ортогоналност (Ortho): Изключена';

  @override
  String get undoAction => 'Отмени';

  @override
  String traceReferenceLayer(String storey) {
    return 'Референтен слой (Trace): $storey';
  }

  @override
  String get toolNavigation => 'Навигация';

  @override
  String get toolColumn => 'Колона';

  @override
  String get toolShearWall => 'Шайба';

  @override
  String get toolSlab => 'Плоча';

  @override
  String get toolOpening => 'Отвор';

  @override
  String get toolCantilevers => 'Еркери';

  @override
  String circularColumnPreset(int diameter) {
    return 'Ø$diameter кръгла';
  }

  @override
  String get rotate90 => 'Завърти на 90°';

  @override
  String get wallThicknessLabel => 'Дебелина на шайба: ';

  @override
  String get undoPoint => 'Отмени точка';

  @override
  String closeSlab(int count) {
    return 'Затвори ($count)';
  }

  @override
  String closeOpening(int count) {
    return 'Затвори ($count)';
  }

  @override
  String get storeyManagerTitle => 'Етажен Мениджър (Нива & Слоеве)';

  @override
  String get traceReferenceTitle => 'Trace Reference (Блед референтен слой)';

  @override
  String get traceRefNone => 'Изключен';

  @override
  String get traceRefBelow => 'Долен етаж';

  @override
  String get traceRefAbove => 'Горен етаж';

  @override
  String storeyElevationSub(
    String elevation,
    String height,
    int columns,
    int walls,
  ) {
    return 'Кота Z: +$elevation m • H: $height m • $columns кол, $walls шайби';
  }

  @override
  String get changeHeightH => 'Промени височина H';

  @override
  String get deleteStorey => 'Изтрий етаж';

  @override
  String get newStorey => 'Нов етаж';

  @override
  String get duplicateTypical => 'Дублирай типови';

  @override
  String get storeyClearHeight => 'Светла височина на етажа (m)';

  @override
  String get cantileverAnalysisTitle =>
      'Анализ на Еркери (Конзоли & Провисване)';

  @override
  String get totalCantilevers => 'Общо еркери';

  @override
  String get cornerCantilevers => 'Ъглови двойни';

  @override
  String get criticalZones => 'Критични зони';

  @override
  String get maxDeflection => 'Макс. провисване';

  @override
  String get eurocodeStandardInfo =>
      'БДС EN 1992-1-1 (EC2): Гранично провисване flim = Lcant / 250. Включено пълзене на бетона φ = 2.5 и фасаден товар.';

  @override
  String get noCantileversFound =>
      'Няма засечени конзолни зони или еркери.\nВсички плочи стъпват изцяло върху колони/шайби.';

  @override
  String get propLengthL => 'Дължина L';

  @override
  String get propSlabH => 'Плоча h';

  @override
  String deflectionFtot(String value) {
    return 'Провисване ftot: $value mm';
  }

  @override
  String deflectionLimitFlim(String value) {
    return 'Лимит flim: $value mm';
  }

  @override
  String get structural3dTitle => '3D Конструктивен Модел';

  @override
  String get shadingModeTitle => 'Режим на осветяване';

  @override
  String get centerView => 'Центрирай изглед';

  @override
  String get allStoreys => 'Всички етажи';

  @override
  String get shadingWireframe => 'Прозрачен (Телена мрежа)';

  @override
  String get shadingSolid => 'Бял солид';

  @override
  String get shadingShadedEdges => 'Осветен с ръбове';

  @override
  String get shadingNormals => 'Нормали на повърхнините';

  @override
  String get snapEndpoint => 'Край';

  @override
  String get snapMidpoint => 'Среда';

  @override
  String get snapOpeningEdge => 'Ръб на отвор';

  @override
  String get snapOpeningCenter => 'Център на отвор';

  @override
  String get snapModuleStep => 'Модулна стъпка';

  @override
  String get snapCenter => 'Център';

  @override
  String get snapQuadrant => 'Квадрант';

  @override
  String get snapApparentIntersection => 'Въображаемо пресичане';

  @override
  String get snapNearest => 'Най-близка';

  @override
  String get snapPerpendicular => 'Перпендикуляр';

  @override
  String get snapPoint => 'Точка';

  @override
  String get snapOrtho => 'Орто';

  @override
  String previewColumnTag(int width, int height) {
    return 'Колона $width x $height cm';
  }

  @override
  String previewCircularColumnTag(int diameter) {
    return 'Колона Ø$diameter cm';
  }

  @override
  String get previewWallStartTag => 'Шайба: начало на стена';

  @override
  String get previewWallEndTag => 'Шайба: край на стена';

  @override
  String previewSlabVertexTag(int index) {
    return 'Плоча: точка $index';
  }

  @override
  String get cantileverTypeLinear => 'Линеен еркер (еднопосочна конзола)';

  @override
  String get cantileverTypeCorner => 'Двоен ъглов еркер (двупосочна конзола)';

  @override
  String get cantileverTypeTransfer =>
      'Трансферен еркер (колона върху конзола)';

  @override
  String get riskLevelSafe => 'В норма (Безопасно)';

  @override
  String get riskLevelWarning => 'Внимание (Повишено провисване)';

  @override
  String get riskLevelCritical => 'Критично (Риск от недопустими деформации)';

  @override
  String storeyLevelName(int number, String elevation) {
    return 'Етаж $number (Кота +$elevation)';
  }

  @override
  String storeyTypicalName(int number, String source) {
    return 'Етаж $number (Типов от $source)';
  }

  @override
  String get hardwareAcceleration => 'Хардуерно GPU ускорение';

  @override
  String get gpuAccelerationActive => 'Хардуерно GPU ускорение (Активно)';

  @override
  String get gpuAccelerationInactive => 'Хардуерно GPU ускорение (Изключено)';

  @override
  String get structuralFilterActive => 'Филтър подложка (Вкл.)';

  @override
  String get structuralFilterInactive => 'Филтър подложка (Изкл.)';

  @override
  String get structuralFilterNoWallsFound =>
      'Няма разпознати специфични слоеве за стени; показани са всички слоеве';

  @override
  String get floatingColumnBadge => 'НАСАДЕНА';

  @override
  String alignedOffsetFlush(String offset) {
    return '$offset m (Прилепено)';
  }

  @override
  String get layersTabTitle => 'Слоеве';

  @override
  String get layersTabHint =>
      'Задръжте елемент от чертежа, за да скриете или изолирате слоя му';

  @override
  String get underlayFilterTitle => 'Филтър подложка';

  @override
  String get underlayFilterSubtitle =>
      'Изберете кои CAD слоеве да се показват при активен филтър';

  @override
  String get underlayFilterAutoReset => 'Автоматично (Стени и оси)';

  @override
  String get underlayFilterSelectAll => 'Всички слоеве';

  @override
  String get underlayFilterClearAll => 'Изчисти';

  @override
  String get syncColumnsAcrossStoreys => 'Синхронизирай колоните по нива';

  @override
  String syncColumnsSuccess(int count) {
    return '$count колони са синхронизирани по нива';
  }

  @override
  String layerHiddenNotice(String layer) {
    return 'Слоят \"$layer\" е скрит';
  }

  @override
  String get filteringUnderlay => 'Прилагане на филтър за подложка...';

  @override
  String get searchLayers => 'Търсене на слой...';

  @override
  String get manageUnderlayFilter => 'Настройка на филтъра';

  @override
  String get previewSlabCorner1Tag => 'Плоча: посочете 1-ви ъгъл';

  @override
  String get previewSlabCorner2Tag => 'Плоча: посочете срещуположен ъгъл';

  @override
  String cantileverExtrudeDepth(String depth) {
    return 'Еркер: $depth m';
  }

  @override
  String get slabEdgeExtrudeTooltip =>
      'Изтеглете средата на отсечката за еркер';

  @override
  String slabParallelAligned(String distance) {
    return 'Прилепено към линия: $distance m';
  }

  @override
  String get slabPointByPointPrompt => 'Поставяйте точки със снап';

  @override
  String get openingPointByPointPrompt => 'Поставяйте точки на отвора със снап';

  @override
  String get staircase2PointPrompt =>
      'Докоснете 1-ви ъгъл, след това 2-ри за стълбище';

  @override
  String get cancelSlab => 'Откажи плоча';

  @override
  String slabRectDimensions(String width, String height) {
    return 'Плоча: $width x $height m';
  }

  @override
  String get moveElement => 'Премести';

  @override
  String get rotateElement => 'Завърти 90°';

  @override
  String get mirrorElement => 'Огледало';

  @override
  String get columnDeleted => 'Колоната е изтрита';

  @override
  String selectedColumnTitle(String dimensions) {
    return 'Избрана колона $dimensions';
  }

  @override
  String get dragToMoveTooltip => 'Задръжте и плъзнете за преместване';

  @override
  String get slabCorrectionTitle => 'Корекция на плоча';

  @override
  String get slabOffsetLabel => 'Отместване';

  @override
  String get slabRotateLabel => 'Ротация';

  @override
  String get slabPointsMerged => 'Точките са обединени';

  @override
  String slabPointDeleted(int number) {
    return 'Точка $number е изтрита';
  }

  @override
  String get slabVertexInserted => 'Добавена е нова точка в средата';

  @override
  String get slabMinPointsWarning => 'Плочата трябва да има поне 3 точки';

  @override
  String get deleteSlab => 'Изтрий плоча';

  @override
  String get slabDeleted => 'Плочата е изтрита';

  @override
  String get editSlabAction => 'Корекция на плоча';

  @override
  String get selectedSlabTitle => 'Избрана плоча';

  @override
  String get duplicateElement => 'Дублирай';

  @override
  String get flipSide => 'Обърни страна';

  @override
  String selectedWallTitle(String dimensions) {
    return 'Избрана шайба $dimensions';
  }

  @override
  String get columnShapeLShape => 'Г-образна 50x50/25';

  @override
  String get toolBeam => 'Греда';

  @override
  String selectedBeamTitle(String dimensions) {
    return 'Избрана греда $dimensions';
  }

  @override
  String selectedOpeningTitle(String dimensions) {
    return 'Избран отвор $dimensions';
  }

  @override
  String get deleteVertex => 'Изтрий точка';

  @override
  String get beamPreset25x50 => '25x50';

  @override
  String get beamPreset25x60 => '25x60';

  @override
  String get beamPreset25x40 => '25x40';

  @override
  String get openingPresetShaft => 'Щранг 0.40x0.60';

  @override
  String get openingPresetStairs => 'Стълбище 2.40x4.50';

  @override
  String get openingPresetElevator => 'Асансьор 1.80x2.00';

  @override
  String get openingPresetCustom => 'Свободен отвор';

  @override
  String get deleteOpening => 'Изтрий отвор';

  @override
  String get toolGridAxis => 'Осова линия';

  @override
  String selectedGridAxisTitle(String name) {
    return 'Осова линия $name';
  }

  @override
  String get deleteGridAxis => 'Изтрий ос';

  @override
  String get renameGridAxis => 'Преименувай';

  @override
  String get firstWallSidePrompt => 'Изберете първа страна на стена';

  @override
  String get secondWallSidePrompt => 'Изберете срещуположна страна';

  @override
  String get snapIntersection => 'Пресечна точка';

  @override
  String get verticalCapacityTitle => 'Вертикален капацитет (EC2)';

  @override
  String get verticalCapacitySubtitle =>
      'Смачкване на колони, пробиване на плоча и провисване';

  @override
  String get columnCrushingTitle => 'Смачкване на колони';

  @override
  String get punchingShearTitle => 'Пробиване на плоча';

  @override
  String get slabDeflectionTitle => 'Препоръчителна дебелина на плоча';

  @override
  String get foundationPressureTitle => 'Натоварване на основите';

  @override
  String get totalBaseLoad => 'Общ вертикален товар';

  @override
  String get criticalColumns => 'Критични колони';

  @override
  String get punchingRisks => 'Риск от пробиване';

  @override
  String get maxSpanLabel => 'Макс. светъл отвор';

  @override
  String get recommendedThicknessLabel => 'Препоръчителна дебелина';

  @override
  String get axialUtilizationLabel => 'Осов натиск (EC2)';

  @override
  String get punchingStressLabel => 'Срязване при пробиване';

  @override
  String get statusSafe => 'В норма';

  @override
  String get statusWarning => 'Повишено натоварване';

  @override
  String get statusCritical => 'Критично претоварване';

  @override
  String get ec2FeasibilityButton => 'EC2 Капацитет';

  @override
  String columnRequiredSection(String section) {
    return 'Изисква минимум $section';
  }

  @override
  String storeyColumnLoad(String storey, String ned, String nrd, String ratio) {
    return '$storey: Ned = $ned kN / Nrd = $nrd kN ($ratio%)';
  }

  @override
  String get seismicAnalysisTitle => 'Предварителна сеизмична оценка';

  @override
  String get seismicAnalysisSubtitle =>
      'Показатели за схема — без доказано съответствие с EC8';

  @override
  String get centerOfMass => 'Център на масите (CM)';

  @override
  String get centerOfRigidity => 'Център на коравините (CR)';

  @override
  String get seismicEccentricity => 'Сеизмичен ексцентрицитет';

  @override
  String get torsionalSensitivity => 'Усуквателна чувствителност';

  @override
  String get shearWallRatio => 'Покритие с шайби';

  @override
  String get floatingColumnsTitle => 'Насадени колони';

  @override
  String get discontinuousWallsTitle => 'Прекъснати шайби';

  @override
  String get softStoreyTitle => 'Мек етаж';

  @override
  String get beamSizingTitle => 'Сечения на греди';

  @override
  String get openingsProximityTitle => 'Отвори в плочата';

  @override
  String get ec8SeismicButton => 'EC8 Сеизмичност';

  @override
  String beamDepthWarning(int depth) {
    return 'Препоръчителна височина: мин. $depth cm';
  }

  @override
  String floatingColumnWarning(String name, String storey) {
    return 'Колона $name на $storey е насадена върху плочата (липсва долна опора)!';
  }

  @override
  String get architectCommandReview => 'Прегледай. ✓ записва, X отказва.';

  @override
  String get architectCommandAim => 'Задай промяната. X отказва.';

  @override
  String get applyAction => 'Приложи';

  @override
  String get offsetAction => 'Офсет';

  @override
  String get renameColumnTitle => 'Преименуване на колона';

  @override
  String get renameBeamTitle => 'Преименуване на греда';

  @override
  String get designationLabel => 'Обозначение (напр. К1, К2, С1)';

  @override
  String get keepBoth => 'Запази и двете';

  @override
  String get deletePrevious => 'Изтрий предишната';

  @override
  String get offsetCreatedTitle => 'Офсетът е създаден';

  @override
  String deletePreviousAxisPrompt(String name) {
    return 'Желаете ли да изтриете предишната ос \"$name\"?';
  }

  @override
  String deletePreviousColumnPrompt(String name) {
    return 'Желаете ли да изтриете предишната колона \"$name\"?';
  }

  @override
  String offsetWithDuplication(String item) {
    return 'Офсет с дублиране: $item';
  }

  @override
  String get distanceMeters => 'Разстояние (метри)';

  @override
  String get duplicationDirection => 'Посока на дублиране:';

  @override
  String get directionLeft => 'Наляво';

  @override
  String get directionRight => 'Надясно';

  @override
  String get directionUp => 'Нагоре';

  @override
  String get directionDown => 'Надолу';

  @override
  String get specifyDirectionByDrag => 'Укажи посока с влачене на екрана';

  @override
  String dragForDirectionReleaseToOffset(String distance) {
    return 'Плъзнете за посока • Пуснете за офсет ($distance m)';
  }

  @override
  String get columnDimensionsTitle => 'Размери на колона';

  @override
  String get widthCm => 'Ширина (cm)';

  @override
  String get heightCm => 'Височина (cm)';

  @override
  String get shapeRectangular => 'Правоъгълна';

  @override
  String get shapeCircular => 'Кръгла';

  @override
  String get shapeLShape => 'L-образна';

  @override
  String get shearWallThicknessTitle => 'Дебелина на шайба';

  @override
  String get thicknessCm => 'Дебелина (cm)';

  @override
  String get beamDimensionsTitle => 'Размери на греда';

  @override
  String get widthBCm => 'Ширина b (cm)';

  @override
  String get depthHCm => 'Височина h (cm)';

  @override
  String get slabThicknessTitle => 'Дебелина на плочата';

  @override
  String get slabThicknessHCm => 'Дебелина h (cm)';

  @override
  String get axisNameTitle => 'Име на ос';

  @override
  String get axisNameLabel => 'Име / номер на ос (напр. 1, A, 1-1)';

  @override
  String get shearWallTitle => 'Шайба';

  @override
  String get beamTitle => 'Греда';

  @override
  String get slabOpeningTitle => 'Отвор в плоча';

  @override
  String get openingShaftTitle => 'Щранг';

  @override
  String get openingStaircaseTitle => 'Стълбищен отвор';

  @override
  String get openingElevatorTitle => 'Асансьорна шахта';

  @override
  String gridAxisTitle(String name) {
    return 'Ос \"$name\"';
  }

  @override
  String get structuralElevationLabel => 'К.К.';

  @override
  String get layersTooltip => 'Слоеве на подложката';

  @override
  String get dimensionsEllipsis => 'Размери...';

  @override
  String get otherEllipsis => 'Друга...';

  @override
  String get hiddenBeamLabel => 'скрита';

  @override
  String get shaftOpeningLabel => 'Шахта';

  @override
  String get elevatorOpeningLabel => 'Асансьор';

  @override
  String get stairsOpeningLabel => 'Стълбище';

  @override
  String get nameEllipsis => 'Име...';

  @override
  String get pointsAbbr => 'т.';

  @override
  String get previewOpeningCorner2Tag => 'Отвор: избери срещуположен ъгъл';

  @override
  String get cancelOpening => 'Отказ от отвор';

  @override
  String get seismicStatMaxEccentricity => 'Макс. ексц.';

  @override
  String get seismicStatTorsion => 'Усукване';

  @override
  String get seismicStatusHigh => 'ВИСОКО';

  @override
  String get seismicStatusNormal => 'В норма';

  @override
  String get seismicStatFloatingColumns => 'Насадени колони';

  @override
  String get seismicStatShearWallsEc8 => 'Дял шайби*';

  @override
  String get seismicStatusDeficit => 'ДЕФИЦИТ';

  @override
  String get seismicStatusOkCoverage => '≥1%*';

  @override
  String get seismicTabBalance => 'Баланс (CM/CR)';

  @override
  String get seismicTabWalls => 'Шайби (%)';

  @override
  String get seismicTabRegularity => 'Регулярност';

  @override
  String get seismicTabBeamsOpenings => 'Греди/Отвори';

  @override
  String get seismicNoStoreys => 'Няма данни за етажи в проекта.';

  @override
  String get seismicEccentricityTitle => 'Сеизмичен ексцентрицитет';

  @override
  String get seismicTorsionSensitive => 'Усуквателно чувствителна';

  @override
  String get seismicBalanced => 'Балансирана';

  @override
  String get seismicEccentricityXLabel => 'Ексцентрицитет X (ex)';

  @override
  String get seismicEccentricityYLabel => 'Ексцентрицитет Y (ey)';

  @override
  String get seismicLimitEc8Label => 'Ориентир за ексц.';

  @override
  String get seismicTorsionStiffEccentric => 'Торзионно устойчива (e > 0.30·r)';

  @override
  String get seismicStatusEccentricShort => 'Ексцентрична';

  @override
  String get seismicTorsionalRadiiLabel => 'Торзионни радиуси (rx, ry)';

  @override
  String get seismicMassRadiusLabel => 'Инерционен радиус (ls)';

  @override
  String get seismicLimitEc8Formula => '≤ 0.30·r (EC8)';

  @override
  String get seismicShearWallCoverageTitle =>
      'Площен дял на шайбите — евристика';

  @override
  String get seismicOkMinCoverage => 'Ориентир ≥1%';

  @override
  String get seismicDeficitMinCoverage => 'Ориентир <1%';

  @override
  String get seismicWallCoverageXLabel => 'Покритие по X (ρ_wx):';

  @override
  String get seismicWallCoverageYLabel => 'Покритие по Y (ρ_wy):';

  @override
  String seismicWallRecommendationText(String area) {
    return 'Ориентир в приложението: 1.0% площ на свързаните шайби във всяко направление спрямо нетна етажна площ ($area m²). Това не е универсален минимум по Еврокод 8 или доказателство за сеизмична носимоспособност.';
  }

  @override
  String get seismicFloatingColumnsTitle =>
      'Насадени колони (Floating / Transfer Columns)';

  @override
  String seismicCountFound(int count) {
    return '$count открити';
  }

  @override
  String get seismicNoFloatingColumnsText =>
      'Няма насадени колони. Всички колони по височината стъпват надеждно върху вертикални опори на долните етажи.';

  @override
  String get seismicCriticalEc8FloatingText =>
      'КРИТИЧНО ЗА ЗЕМЕТРЪС (EC8 §4.2.3.3): Насадените колони предават целия си сеизмичен и вертикален товар точково върху плочата!';

  @override
  String seismicFloatingColItem(String storey, String columns) {
    return '• $storey: Колони $columns са насадени без колона отдолу.';
  }

  @override
  String get seismicSoftStoreyTitle => 'Проверка за Мек етаж (Soft Storey)';

  @override
  String get seismicDanger => 'ОПАСНОСТ';

  @override
  String get seismicNone => 'НЯМА';

  @override
  String get seismicSoftStoreyDangerText =>
      'Установена е рязка загуба на коравина (> 30%) между съседни етажи. Това създава предпоставка за етажен механизъм на разрушение при земетръс.';

  @override
  String get seismicSoftStoreyOkText =>
      'Коравината между етажите се изменя плавно по височина (без меки етажи).';

  @override
  String get seismicNoBeamsOrOpenings =>
      'Няма дефинирани греди или отвори в плочите.';

  @override
  String get seismicBeamSizingTitle =>
      'Предварително оразмеряване на греди (h = L/10 - L/12):';

  @override
  String seismicSpanM(String span) {
    return 'Отвор L = $span m';
  }

  @override
  String get seismicOpeningsProximityTitle =>
      'Геометрична близост на отвори — ориентир 0,70 m';

  @override
  String seismicRecFloatingCols(String names) {
    return 'Колони $names са НАСАДЕНИ върху плочата (без колона отдолу). Това е сериозна сеизмична уязвимост! ';
  }

  @override
  String seismicRecHighTorsion(String ecc, int pct) {
    return 'Силно усукване: ексцентрицитет $ecc m ($pct%). ';
  }

  @override
  String get seismicRecAddWallEast =>
      'Препоръка: добавете шайба в източната (дясна) част. ';

  @override
  String get seismicRecAddWallWest =>
      'Препоръка: добавете шайба в западната (лява) част. ';

  @override
  String get seismicRecAddWallNorth =>
      'Препоръка: добавете шайба в северната част. ';

  @override
  String get seismicRecAddWallSouth =>
      'Препоръка: добавете шайба в южната част. ';

  @override
  String seismicRecDeficitBoth(String rx, String ry) {
    return 'Дефицит на шайби в двете направления (X: $rx%, Y: $ry% < 1.0%). Препоръчват се допълнителни шайби. ';
  }

  @override
  String seismicRecDeficitX(String rx) {
    return 'Дефицит на шайби по X ($rx% < 1.0%). Препоръчва се шайба по направление X. ';
  }

  @override
  String seismicRecDeficitY(String ry) {
    return 'Дефицит на шайби по Y ($ry% < 1.0%). Препоръчва се шайба по направление Y. ';
  }

  @override
  String get seismicRecBalanced =>
      'Няма сигнал от предварителните показатели за схемата. Съответствие с EC8 не е доказано. ';

  @override
  String seismicRecTorsionStiffEccentric(
    String rx,
    String ry,
    String ls,
    String ecc,
  ) {
    return 'Торзионно устойчива схема (rx=$rx m, ry=$ry m ≥ ls=$ls m), но структурният ексцентрицитет ($ecc m) надвишава 0.30·r. Изисква се 3D пространствен динамичен модален анализ съгласно Еврокод 8. ';
  }

  @override
  String seismicRecTorsionRegular(String rx, String ry, String ls) {
    return 'Регулярна в план по EC8 §4.2.3.2 (rx=$rx m, ry=$ry m ≥ ls=$ls m, e ≤ 0.30·r). Отличен сеизмичен баланс. ';
  }

  @override
  String seismicRecTorsionFlexible(String rx, String ry, String ls) {
    return 'Усукващо податлива система по EC8 §4.2.3.2 (rx=$rx m, ry=$ry m < ls=$ls m). Недостатъчна периферна торзионна коравина! Препоръчват се допълнителни периферни шайби/колони. ';
  }

  @override
  String get seismicRecSoftStoreyPrefix =>
      'ВНИМАНИЕ: МЕК ЕТАЖ! Коравината на този етаж е с над 30% по-ниска от горния. ';

  @override
  String seismicRecBeamDepthInsufficient(
    String span,
    int depth,
    int recW,
    int recH,
  ) {
    return 'За отвор L = $span m, височина $depth cm е недостатъчна. Препоръчва се греда ${recW}x$recH cm.';
  }

  @override
  String seismicRecBeamWidthInsufficient(int width, int depth) {
    return 'Ширина $width cm е под сеизмичния минимум (25 cm по EC8). Препоръчва се 25x$depth cm.';
  }

  @override
  String seismicRecBeamSizingOk(int width, int depth, String span) {
    return 'Сечение ${width}x$depth cm е напълно оразмерено за отвор L = $span m.';
  }

  @override
  String seismicRecOpeningClose(String dist, String support) {
    return 'Отстояние между контурите на отвора и $support: $dist m — под ориентировъчните 0,70 m. Необходима е отделна проверка за пробиване и окантване.';
  }

  @override
  String seismicRecOpeningSafe(String dist, String support) {
    return 'Отстояние между контурите на отвора и $support: $dist m. Геометричният ориентир 0,70 m не е нарушен; пробиване не е проверено.';
  }

  @override
  String get seismicNoSlabBadge => 'Липсва плоча';

  @override
  String get seismicNoSlabEccentricity => 'Невъзможно без плоча';

  @override
  String get seismicRecNoSlabDiaphragm =>
      'Липсва подова плоча на този етаж. Съгласно Еврокод 8 и строителната динамика, над колоните и шайбите е необходима плоча, която да формира хоризонтална сеизмична диафрагма и да позволи изчисляване на Центъра на масите (CM), Центъра на коравината (CR) и ексцентрицитета.';

  @override
  String seismicRecDisconnectedWalls(String names) {
    return 'Шайби $names са разположени извън очертанията на плочата и не са свързани с подовата диафрагма. Те са изключени от пресмятането на коравината (CR) и сеизмичния център.';
  }

  @override
  String seismicRecDisconnectedCols(String names) {
    return 'Колони $names са разположени извън очертанията на плочата и не са свързани с подовата диафрагма.';
  }

  @override
  String seismicWallsOutsideSlabWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count шайби извън плочата (изключени от диафрагмата)',
      one: '1 шайба извън плочата (изключена от диафрагмата)',
    );
    return '$_temp0';
  }

  @override
  String get seismicNoSlabWallCoverage =>
      'Не може да се пресметне процентно покритие на шайбите без подова плоча.';

  @override
  String get seismicPreliminaryBalanced => 'Без сигнал от модела';

  @override
  String get seismicRigidityUnavailable =>
      'Напречната схема не може да се оцени: липсват използваеми свързани опори, има неподдържано сечение или неустойчив числен модел. CR и ексцентрицитетът са неопределени.';

  @override
  String get verticalBasePressure => 'Базисен натиск';

  @override
  String get verticalNoColumns => 'Няма дефинирани колони в проекта.';

  @override
  String get verticalPunchingCheckLabel => 'Пробиване (EC2 §6.4):';

  @override
  String verticalRecSlabInsufficient(String span, int cur, int req) {
    return 'При отвор L = $span m, дебелина $cur cm е недостатъчна. Препоръчва се плоча минимум $req cm.';
  }

  @override
  String verticalRecSlabBeamlessDeflection(String span, int cur, int req) {
    return 'При светъл отвор L = $span m без греди, плоча $cur cm ще провисне недопустимо. Препоръчва се минимум $req cm или главни греди 25x50 cm.';
  }

  @override
  String verticalRecSlabSafe(int cur, String span) {
    return 'Дебелината на плочата ($cur cm) е напълно достатъчна за светъл отвор L = $span m.';
  }

  @override
  String verticalRecColOverloaded(
    String name,
    String storey,
    int curW,
    int curH,
    String minSec,
    int storeys,
    String ned,
    String nrd,
  ) {
    return 'Колона $name в $storey не може да е ${curW}x$curH cm, трябва да е минимум $minSec, за да носи $storeys етажа (Ned = $ned kN, капацитет Nrd = $nrd kN).';
  }

  @override
  String verticalRecColWarning(
    String name,
    String storey,
    int util,
    String minSec,
  ) {
    return 'Колона $name в $storey е близо до капацитета си ($util%). Препоръчва се преминаване към $minSec.';
  }

  @override
  String verticalRecColSafe(
    String name,
    int curW,
    int curH,
    String storey,
    int storeys,
    int util,
  ) {
    return 'Колона $name (${curW}x$curH cm) в $storey поема $storeys етажа напълно безопасно ($util%).';
  }

  @override
  String verticalRecPunchingRisk(
    String name,
    String ved,
    String vrdc,
    int slabH,
  ) {
    return 'Риск от пробиване на плочата при $name (v_Ed = $ved MPa > v_Rd,c = $vrdc MPa). Препоръчва се капител (drop panel), плоча $slabH cm или по-голяма колона.';
  }

  @override
  String verticalRecPunchingProtectedByBeams(String name) {
    return 'Колона $name е защитена от пробиване: товарът от плочата се поема директно от главните носещи греди.';
  }

  @override
  String verticalTabColumns(int count) {
    return 'Колони ($count)';
  }

  @override
  String verticalTabSlabs(int count) {
    return 'Плочи ($count)';
  }

  @override
  String get verticalTabFoundations => 'Основи';

  @override
  String verticalStoreysCarried(
    String storey,
    int storeys,
    String storeysLabel,
    String area,
  ) {
    return '$storey • Носи $storeys $storeysLabel • Atrib = $area m²';
  }

  @override
  String get verticalStoreySingle => 'етаж';

  @override
  String get verticalStoreyPlural => 'етажа';

  @override
  String get verticalAxialCompressionLabel => 'Осов натиск (EC2 §5.8):';

  @override
  String get verticalNoSlabs => 'Няма данни за плочи в проекта.';

  @override
  String verticalSlabStoreyTitle(String storey) {
    return 'Таванна плоча над $storey';
  }

  @override
  String get verticalSlabStatusOk => 'В норма';

  @override
  String get verticalSlabStatusEnlarge => 'Препоръчва се уголемяване';

  @override
  String get verticalSlabStatusUnknown => 'Неопределено';

  @override
  String get verticalClearSpanLmax => 'Светъл отвор (Lmax)';

  @override
  String get verticalCurrentThicknessH => 'Текуща дебелина (h)';

  @override
  String get verticalRequiredThicknessEc2 => 'Изисквана (EC2 §7.4)';

  @override
  String get verticalFoundationsEvaluation =>
      'Оценка на натоварването върху основите';

  @override
  String get verticalTotalBaseLoadNed =>
      'Общ вертикален товар в основата (Ned,base):';

  @override
  String get verticalFootprintArea => 'Застроена площ (фундаментна основа):';

  @override
  String get verticalMeanBasePressure =>
      'Среден базисен натиск върху почвата (σ_base):';

  @override
  String verticalBasePressureSafeText(String pressure) {
    return 'Базисният натиск ($pressure kPa) е в стандартните граници за фундаментна плоча/ивични основи в умерени до добри почви (R0 >= 200 kPa).';
  }

  @override
  String verticalBasePressureHighText(String pressure) {
    return 'Базисният натиск ($pressure kPa) е висок. Препоръчва се цялостна фундаментна плоча (mat foundation) или пилотно фундиране след геоложки доклад.';
  }

  @override
  String get toolMeasure => 'Мярка';

  @override
  String get bimMeasureGestureHint =>
      'Плъзни за навигация · Докосни за точка · Задръж за прецизност · 2 пръста за мащаб';

  @override
  String get distanceCentimeters => 'Разстояние (см)';

  @override
  String get loadStructuralModule => 'Зареди конструктивния модул';

  @override
  String get updatingLayers => 'Обновяване на слоевете...';

  @override
  String get isolateStructuralLayers => 'Изолирай конструктивни';

  @override
  String get showAllLayers => 'Всички слоеве';

  @override
  String get layersPreparationTitle => 'Подготовка на слоеве за BIM';

  @override
  String get layersPreparationSubtitle =>
      'Скрийте излишните архитектурни слоеве (мебели, текстове, щриховки) за максимална прегледност и бързина.';

  @override
  String get exportBimModel => 'Експорт на BiM модел';

  @override
  String get exportBimJson => 'BiM проект (JSON)';

  @override
  String get exportStructuralDxf => 'Конструктивен AutoCAD (DXF)';

  @override
  String get exportSuccess => 'Моделът беше експортиран успешно';

  @override
  String exportFailed(String error) {
    return 'Неуспешен експорт: $error';
  }

  @override
  String slabOverStorey(String storey) {
    return 'Плоча над $storey';
  }

  @override
  String get shearWallSizePreset => '25×150 см';

  @override
  String get shearWallSizePresetAlt => '25×120 см';

  @override
  String get customWallDimensions => 'Произволна шайба...';

  @override
  String measuredDistance(String meters, String cm) {
    return 'Разстояние: $meters m ($cm cm)';
  }

  @override
  String measuredDelta(String dx, String dy) {
    return 'ΔX = $dx m, ΔY = $dy m';
  }

  @override
  String get clearMeasurement => 'Изчисти';

  @override
  String get columnNamePrefix => 'К';

  @override
  String get shearWallNamePrefix => 'Ш';

  @override
  String slabSectionElevationMarker(String elevation) {
    return 'К.К. $elevation';
  }

  @override
  String slabThicknessLabel(String thickness) {
    return 'd = $thickness cm';
  }

  @override
  String get autoDetectWallsAndAxes => 'Автоматично откриване на стени и оси';

  @override
  String autoDetectWallsPrompt(String thickness, String unit, String layer) {
    return 'Открити са зидове ($thickness $unit) в \"$layer\". Желаете ли да изолирате стените в чист слой и да генерирате осови линии?';
  }

  @override
  String get isolateWallsAndGenerateAxes => 'Изолирай стените и генерирай оси';

  @override
  String wallsAndAxesGeneratedSuccess(
    int axesCount,
    int wallsCount,
    String unit,
  ) {
    return 'Генерирани $axesCount оси и изолирани $wallsCount стенни контура ($unit)';
  }

  @override
  String get noWallsDetected =>
      'Не са открити двойки стени (20-30 см) в чертежа';

  @override
  String wallCandidatesFound(int pairCount, String length) {
    return 'Открити $pairCount двойки стени ($length м)';
  }

  @override
  String get autoDetectWallsSubtitle =>
      'Открива стени 20-30 см, изолира контурите им в WALLS_250 и чертае осови линии.';

  @override
  String get stripFootingFoundation => 'Ивични основи (Кота ±0.00)';

  @override
  String get matFoundation => 'Фундаментна плоча (Кота ±0.00)';

  @override
  String foundationFootingLabel(int width) {
    return 'Основа • b = $width см';
  }

  @override
  String overheadSlabLabel(String elev) {
    return 'Плоча (+$elev м)';
  }

  @override
  String get bimProjects => 'BiM Проекти';

  @override
  String get bimProjectsSubtitle =>
      'Конструктивни модели и многоетажни чертежи';

  @override
  String get bimProjectLibraryTitle => 'Библиотека с BiM Проекти';

  @override
  String get bimProjectNew => 'Нов BiM Проект';

  @override
  String get bimProjectName => 'Име на проекта';

  @override
  String get bimProjectNameHint => 'напр. Жилищна сграда Флора';

  @override
  String get bimProjectLocation => 'Местоположение / Град';

  @override
  String get bimProjectLocationHint => 'напр. София, България';

  @override
  String get bimProjectStoreysSection => 'Етажи и подложки';

  @override
  String get bimProjectAddUnderlay => 'Зареди подложка';

  @override
  String get bimProjectReplaceUnderlay => 'Смени подложка';

  @override
  String get bimProjectNoUnderlay => 'Няма заредена подложка';

  @override
  String get bimProjectUnderlayFormatError =>
      'Моля, изберете валиден CAD чертеж във формат .dxf, .dwg или .kcad.';

  @override
  String get bimProjectElevation => 'Кота (м)';

  @override
  String get bimProjectHeight => 'Височина (м)';

  @override
  String get bimProjectStoreyName => 'Име на етаж';

  @override
  String get bimProjectQuickSetup => 'Бърза настройка на етажи';

  @override
  String get bimProjectBasementCount => 'Подземни етажи';

  @override
  String get bimProjectAboveGroundCount => 'Надземни етажи';

  @override
  String get bimProjectFloorHeight => 'Етажна височина (м)';

  @override
  String get bimProjectGenerateStoreys => 'Генерирай етажи';

  @override
  String get bimProjectAddStorey => 'Добави етаж';

  @override
  String get bimProjectDeleteStorey => 'Изтрий етаж';

  @override
  String get bimProjectCreateButton => 'Създай проект';

  @override
  String get bimProjectStatusAlignment => 'Чака подравняване';

  @override
  String get bimProjectStatusReady => 'Подравнен • Готов за BiM';

  @override
  String bimProjectStoreysCount(int count) {
    return '$count етажа';
  }

  @override
  String get bimProjectOpen => 'Отвори модела';

  @override
  String get bimProjectAlignStoreys => 'Подравни чертежи';

  @override
  String get bimProjectDeleteConfirmTitle => 'Изтриване на проект?';

  @override
  String bimProjectDeleteConfirmMessage(String name) {
    return 'Сигурни ли сте, че искате да изтриете \"$name\"? Всички конструктивни елементи и чертежи ще бъдат изтрити.';
  }

  @override
  String get bimProjectRename => 'Преименувай';

  @override
  String get bimAlignmentTitle => 'Подравняване на чертежи';

  @override
  String get bimAlignmentInstructions =>
      'Задръжте с пръст, за да поставите водеща контролна точка (напр. пресечката на оси 1 и А) на всяка подложка.';

  @override
  String bimAlignmentControlPointSet(String x, String y) {
    return 'Контролната точка е поставена на ($x, $y)';
  }

  @override
  String get bimAlignmentControlPointMissing => 'Изисква се контролна точка';

  @override
  String get bimAlignmentOnionSkin => 'Сравнение с долен етаж';

  @override
  String get bimAlignmentReadyButton => 'Готов съм • Стартирай BiM';

  @override
  String get bimAlignmentConfirmTitle => 'Потвърждение на подравняването';

  @override
  String get bimAlignmentConfirmMessage =>
      'Всички контролни точки са поставени. BiM модулът ще подравни етажите, ще открие стените и ще генерира оси. Продължаване?';

  @override
  String get bimProjectExportStoreyDxf => 'Експорт на етажния чертеж (DXF)';

  @override
  String get bimProjectExportStoreyDxfSubtitle =>
      'Оригинални координати с показаните и конструктивни слоеве';

  @override
  String get bimProjectExportAllZip => 'Експорт на целия проект (ZIP)';

  @override
  String get bimProjectExportAllZipSubtitle =>
      'Всички етажни чертежи + конструктивен BiM модел';

  @override
  String bimProjectExportSuccess(String filename) {
    return 'Успешен експорт: $filename';
  }

  @override
  String get bimProjectNoProjects =>
      'Все още няма BiM проекти. Натиснете \'+\', за да създадете първия си проект.';

  @override
  String get bimProjectManageStoreys => 'Управление на етажи и подложки';

  @override
  String bimProjectBasement(int num) {
    return 'Сутерен $num';
  }

  @override
  String get bimProjectGroundFloor => 'Партер';

  @override
  String bimProjectFloor(int num) {
    return 'Етаж $num';
  }

  @override
  String get bimProjectSaving => 'Запазване на BiM проект...';

  @override
  String get bimProjectUnderlayAttached => 'Подложката е прикачена';

  @override
  String get bimProjectAlignFirstPrompt =>
      'Моля, подравнете всички етажи преди отваряне на BiM дизайнера.';

  @override
  String get bimProjectLoading => 'Зареждане на BiM проект и подложки...';

  @override
  String get cadThemeDarkCad => 'Тъмен CAD фон';

  @override
  String get cadThemePaperWhite => 'Бяла хартия';

  @override
  String get noSlabLayerDetectedOrEmpty =>
      'Няма открит слой за плоча или слоят е празен';

  @override
  String slabLayerAddedToFilter(String layer) {
    return 'Слоят за плоча \"$layer\" е добавен към конструктивния филтър';
  }

  @override
  String get deleteOpeningPoint => 'Изтрий точка';

  @override
  String get openingPointsMerged => 'Точките на отвора са обединени';

  @override
  String get finePositionTitle => 'Позиция и стъпка';

  @override
  String nudgeStepLabel(String step) {
    return 'Стъпка: $step';
  }

  @override
  String get step1cm => '1 cm';

  @override
  String get step5cm => '5 cm';

  @override
  String get step10cm => '10 cm';

  @override
  String get step25cm => '25 cm';

  @override
  String get coordinateXLabel => 'X (m)';

  @override
  String get coordinateYLabel => 'Y (m)';

  @override
  String clearDistanceDimension(String distance) {
    return 'Светло: $distance m';
  }

  @override
  String axialDistanceDimension(String distance) {
    return 'Ос: $distance m';
  }

  @override
  String get flushFaceAligned => 'Подравнено лице';

  @override
  String get refLineCenter => 'Реф: Център';

  @override
  String get refLineLeft => 'Реф: Ляво лице';

  @override
  String get refLineRight => 'Реф: Дясно лице';

  @override
  String get refLineTitle => 'Референтна линия';

  @override
  String get snapToNearest => 'Прилепи към най-близък';

  @override
  String get alignLeftFace => 'Ляво лице';

  @override
  String get alignRightFace => 'Дясно лице';

  @override
  String get alignTopFace => 'Горно лице';

  @override
  String get alignBottomFace => 'Долно лице';

  @override
  String shearWallRefLineChanged(String line) {
    return 'Референтна линия: $line';
  }

  @override
  String get axisLockAuto => 'Авто';

  @override
  String get axisLockX => '↔ Заключи X';

  @override
  String get axisLockY => '↕ Заключи Y';

  @override
  String get axisLockTitle => 'Ограничение по ос';

  @override
  String get equalSpacing => 'Равни разстояния';

  @override
  String equalSpacingDimension(String distance) {
    return '$distance = $distance m';
  }

  @override
  String get clearDistanceToNeighbors => 'Светъл размер до съседи';

  @override
  String clearDistanceLeft(String name, String dist) {
    return 'До $name (наляво): $dist m';
  }

  @override
  String clearDistanceRight(String name, String dist) {
    return 'До $name (надясно): $dist m';
  }

  @override
  String clearDistanceTop(String name, String dist) {
    return 'До $name (нагоре): $dist m';
  }

  @override
  String clearDistanceBottom(String name, String dist) {
    return 'До $name (надолу): $dist m';
  }

  @override
  String get setClearDistanceAction => 'Светъл размер';

  @override
  String get targetClearDistanceLabel => 'Желан светъл размер (m)';

  @override
  String get applyClearDistance => 'Приложи';

  @override
  String get noNeighborsFound => 'Няма съседни елементи по осите';

  @override
  String get precisionMoveActive => 'Преместване';

  @override
  String get confirmMove => 'Потвърди';

  @override
  String get cancelMove => 'Отказ';

  @override
  String get bimProjectEditElevation => 'Редактиране на кота';

  @override
  String get bimProjectSortStoreys => 'Сортирай по кота';

  @override
  String get bimProjectElevationHelper => 'напр. +2,85, 0,00, -3,20';

  @override
  String get bimProjectInvalidElevation => 'Въведете валидна кота в метри.';

  @override
  String get bimProjectDuplicateElevation => 'Вече има етаж с тази кота.';

  @override
  String get bimProjectConvertingUnderlay => 'Конвертиране на подложка…';

  @override
  String get bimProjectDetectingWallsAndSlabs =>
      'Разпознаване на стени и плочи…';

  @override
  String get bimProjectKcadReady => 'KCAD готов';

  @override
  String get bimProjectConversionFailed => 'Неуспешна конверсия на подложката';

  @override
  String get bimProjectReprocessUnderlay => 'Повторен анализ на подложката';

  @override
  String bimSlabLoggiaCount(int count) {
    return 'От тях предложения за лоджии: $count.';
  }

  @override
  String bimSlabProjectionCount(int count) {
    return 'Външни участъци за преглед (цианено): $count. Видът и нивото още не са потвърдени.';
  }

  @override
  String get bimSlabPreviewTitle => 'Предложения за контур на плоча';

  @override
  String get bimSlabPreviewMissing =>
      'Няма записан анализ на контура. Стартирайте повторен анализ на подложката.';

  @override
  String bimSlabPreviewCount(int count) {
    return 'Предложени контури: $count';
  }

  @override
  String get bimSlabPreviewExplanation =>
      'Оранжевите контури са приблизителни предложения. Червените връзки са предположени отвори, които трябва да проверите; могат да се показват и без получен контур. Включете структурния филтър, за да ги видите. Предложението може да обхваща само част от сградата. Дворове, шахти и стълбищни отвори не са класифицирани. Проверете нивото и ръба на бетона. Не е създадена конструктивна плоча.';

  @override
  String bimSlabPreviewRegions(int regions, int unresolved, int gaps) {
    return 'Анализирани области: $regions; без контур: $unresolved; предположени връзки: $gaps.';
  }

  @override
  String bimSlabPreviewSkipped(int count) {
    return 'Необработени области поради ограничението за обем: $count.';
  }

  @override
  String get bimSlabPreviewEmpty =>
      'Не е получен надежден затворен контур. Възможните причини включват прекъсвания или липсващи стени, нееднозначни връзки, много малки затворени площи или прекалено голям чертеж за текущата разделителна способност.';

  @override
  String get cadLayersTitle => 'CAD Слоеве';

  @override
  String cadLayersVisibleCount(int visible, int total) {
    return '$visible от $total слоя са видими';
  }

  @override
  String get cadLayersShowAll => 'Покажи всички';

  @override
  String get cadLayersHideAll => 'Скрий всички';

  @override
  String get cadLayersLineweightForAll => 'Дебелина за всички:';

  @override
  String get cadLayersSelectForAll => 'Избери за всички...';

  @override
  String get cadLayersUnnamed => 'Неименуван слой';

  @override
  String cadLayersObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count обекта',
      one: '1 обект',
    );
    return '$_temp0';
  }

  @override
  String get cadLayersFrozen => 'Замразен';

  @override
  String get cadLayersLineweight => 'Дебелина:';

  @override
  String get cadLayersOriginal => 'Оригинална';

  @override
  String cadLayersOriginalWithMm(String mm) {
    return 'Оригинална ($mm мм)';
  }

  @override
  String cadLayersMm(String mm) {
    return '$mm мм';
  }

  @override
  String get bimGenerateSlabs => 'Генерирай начални плочи';

  @override
  String get bimSlabsAlreadyGenerated =>
      'На този етаж вече има генерирани плочи. Редактирайте ги директно; генерирането няма да презапише промените.';

  @override
  String get bimSlabSeedsEmpty =>
      'Няма валидни контури за плочи. Първо обработете основата.';

  @override
  String bimSlabSeedsReview(int count, int skipped, String thickness) {
    return 'Създаване на $count редактируеми плочи на този етаж; пропуснати: $skipped. Дебелина: $thickness cm, от текущата настройка за плоча.\n\nРъбовете се прилепват само при разстояние под 2 cm. Това са начални предложения: проверете контура, отворите, котите и дебелината преди използване в конструктивната схема.';
  }

  @override
  String get seismicNotEvaluated => 'Неоценено';

  @override
  String get seismicModelAssumptions =>
      'Предварителна схема: корава диафрагма, общи фактори за материал и закрепване и опростени тегла. Напукване, взаимодействие на ядра, случаен ексцентрицитет и 3D поведение не са проверени.';

  @override
  String get seismicOpeningNotEvaluated =>
      'Липсва опора или валидна геометрия на отвора; близостта не е оценена.';

  @override
  String seismicConnectionReview(String names) {
    return 'Непроверена връзка с плочата: $names. Частичният контакт или невалидната/твърде сложна геометрия изискват преглед; коравината и ексцентрицитетът не са оценени.';
  }

  @override
  String get seismicInvalidSlabGeometry =>
      'Неоценено: невалиден контур на плоча или отвор. Проверете самопресичанията, отворите извън плочата и допиращите се/припокрити отвори.';

  @override
  String get seismicOverlappingSlabs =>
      'Неоценено: плочите се припокриват. Уточнете геометрията и товарите, за да не се брои масата два пъти.';

  @override
  String seismicSeparateRegions(int count) {
    return 'Открити са $count несвързани области на плочите. Общ център на коравина и ексцентрицитет не са оценени; необходими са отделни диафрагми или модел на връзките.';
  }

  @override
  String get seismicSlabGeometryLimit =>
      'Неоценено: геометрията на плочите надвишава възможностите на предварителната проверка. Нужен е отделен геометричен преглед.';

  @override
  String seismicRegionTitle(int index, int columns, int walls) {
    return 'Област $index · колони: $columns, шайби: $walls';
  }

  @override
  String seismicRegionSharedSupport(String names) {
    return 'Неоценено: обща опора или неясна принадлежност: $names. Необходим е модел на взаимодействието.';
  }

  @override
  String get seismicRegionScope =>
      'Отделни предварителни модели със собствените тегла на плочите и зададените площни товари. Взаимодействието, гредите между областите и вертикалната непрекъснатост не са оценени.';

  @override
  String get seismicLoadsTitle => 'Товари за сеизмичната маса';

  @override
  String get seismicLoadsScope =>
      'Само за предварителния сеизмичен модел. Собственото тегло 25 × h се добавя отделно. Постоянният товар е без него. При изключена настройка: проектните G/Q и дял 0,3. Дялът се задава от конструктора; не се избира автоматично по Еврокод. Вертикалните и конзолните проверки запазват своите товари.';

  @override
  String get seismicLoadPermanent => 'Допълнителен постоянен товар G';

  @override
  String get seismicLoadVariable => 'Полезен товар Q';

  @override
  String get seismicLoadParticipation => 'Дял на Q за масата (0–1)';

  @override
  String get seismicLoadOverride => 'Отделни стойности за тази плоча';

  @override
  String seismicLoadSlab(int index) {
    return 'Плоча $index';
  }

  @override
  String get seismicInvalidMassLoads =>
      'Неоценено: проверете товарите и дебелината. G и Q трябва да са крайни неотрицателни числа, дялът на Q — между 0 и 1, дебелината — положителна.';

  @override
  String get seismicWallContinuityTitle => 'Непрекъснатост на шайбите';

  @override
  String get seismicWallContinuityScope =>
      'Застъпване на сечението с успоредни шайби на предходния етаж в проекта. Под 100% изисква преглед за отместване, скъсяване или прекъсване. Това не е проверка на носимоспособност; насаждане върху греди/колони и фундаментите не са оценени.';

  @override
  String seismicWallContinuityItem(
    String storey,
    String wall,
    String coverage,
  ) {
    return '$storey · $wall: застъпване $coverage';
  }

  @override
  String get seismicElevationAmbiguous =>
      'Вертикалните проверки са неоценени: има еднакви или невалидни коти. Уточнете нивата на етажите.';

  @override
  String get seismicDirectionalScope =>
      'Отношение на предварителната коравина към горния етаж по X/Y. Под 0,70 е сигнал за преглед, а не нормативна присъда. Сравняват се само еднозначно свързани единични области.';

  @override
  String get seismicRegionTrackingTitle => 'Области между етажите';

  @override
  String get seismicLinkUnique => 'еднозначно застъпване';

  @override
  String get seismicLinkBranching => 'разделяне/сливане — преглед';

  @override
  String get seismicLinkAbsent => 'без застъпване — преглед';

  @override
  String seismicRegionTrackingItem(
    String storey,
    int region,
    String lower,
    String matches,
    String coverage,
    String status,
  ) {
    return '$storey, област $region → $lower, области $matches: $coverage; $status. Геометрична връзка, не доказан път на усилията.';
  }

  @override
  String get ceilingSlabTitle => 'Таванна плоча над етажа';

  @override
  String ceilingSlabContext(String level) {
    return 'Етаж $level · таванна плоча над етажа';
  }

  @override
  String get ceilingExplicitLevel => 'Задай горна конструктивна кота';

  @override
  String get ceilingConcreteTop => 'Горен ръб бетон';

  @override
  String ceilingSlabLevels(String top, String bottom) {
    return 'Горен ръб $top m · долен ръб $bottom m';
  }

  @override
  String get ceilingSlabLevelHint =>
      'Плочата и отворите са над активния етаж. Ниво на бетона: кота на следващия етаж − настилка; за последния етаж: кота + височина − настилка. Зададената кота е за бетон.';

  @override
  String get ceilingSlabInvalid =>
      'Въведете положителна дебелина и кота, при която плочата е над активния етаж и не надвишава следващото ниво.';

  @override
  String get overheadSlabTag => 'Плоча над етажа (таван)';

  @override
  String get slabEdgeOffset => 'Отместване на ръб';

  @override
  String get slabEdgeNumber => 'Ръб';

  @override
  String get slabEdgeDistance => 'Отместване (cm)';

  @override
  String get slabEdgeHint =>
      'Положително: навън. Отрицателно: навътре. Общият ръб се мести и в съседната плоча.';

  @override
  String get slabEdgeInvalid =>
      'Корекцията създава невалиден контур или засяга частично общ ръб. Разделете общата граница на съвпадащи ръбове.';

  @override
  String get cleanSlabContour => 'Почисти контура';

  @override
  String get cleanSlabContourTooltip =>
      'Премахни излишни точки и поправи артефакти';

  @override
  String slabContourCleaned(int count) {
    return 'Контурът на плочата е почистен (премахнати $count излишни точки)';
  }

  @override
  String get slabContourAlreadyClean =>
      'Контурът на плочата вече е чист и оптимален';

  @override
  String get openingNoSlab => 'Първо създайте плочата над етажа.';

  @override
  String get openingInvalidPlacement =>
      'Отворът трябва да е изцяло в една плоча, без да докосва контура или друг отвор.';

  @override
  String get openingAmbiguousOwner =>
      'Повече от една плоча обхваща отвора. Коригирайте застъпването на плочите.';

  @override
  String get openingMissing => 'Избраният отвор вече не съществува.';

  @override
  String get schemeReadinessTitle => 'Проверка преди генериране';

  @override
  String get schemeGeometryReady =>
      'Плочите и стълбището са геометрично готови.';

  @override
  String get schemeReadinessHint =>
      'Това проверява входните обекти. Не генерира колони и шайби и не е конструктивна оценка.';

  @override
  String get schemeEditing => 'Завършете текущата редакция на плочата.';

  @override
  String get schemeMissingStairs =>
      'Поставете отвор от тип „Стълбище“ в покриващата плоча. Асансьорът е допълнителен.';

  @override
  String get schemeAmbiguousLevels =>
      'Етажът или плочата нямат еднозначна принадлежност. Проверете повторени коти и идентификатори.';

  @override
  String get schemeInvalidLevel =>
      'Проверете котата и дебелината на покриващата плоча: долният бетон трябва да е над основата на етажа.';

  @override
  String get schemeInvalidGeometry =>
      'Има невалидна плоча или отвор. Проверете самопресичанията, ръбовете и застъпването на отворите.';

  @override
  String get schemeOverlappingSlabs =>
      'Плочите се застъпват. Коригирайте контурите преди генериране.';

  @override
  String get schemeComputationLimit =>
      'Контурите са твърде сложни за тази проверка. Опростете ги.';

  @override
  String get schemeCeilingLabel => 'Плоча';

  @override
  String get schemeRegionsLabel => 'Отделни области';

  @override
  String get schemeGenerate => 'Предложи колони и шайби';

  @override
  String get schemePreview => 'Начална конструктивна схема';

  @override
  String get schemeVariantCore => 'Вариант 1 · около стълбището';

  @override
  String get schemeVariantLong => 'Вариант 2 · по дългите стени';

  @override
  String get schemeMinSpacing => 'Мин. стъпка между колони (m)';

  @override
  String get schemeTargetSpacing => 'Целева стъпка (m)';

  @override
  String get schemeRebuild => 'Следващ вариант';

  @override
  String get schemeConfirm => 'Потвърждавам показаните контури и отвори';

  @override
  String get schemeAccept => 'Приеми предложението';

  @override
  String get schemeNoWalls =>
      'Няма разпознати плътни стенни участъци. Осите сами по себе си не разрешават колони в помещенията.';

  @override
  String get schemeNoCandidates =>
      'Няма свободни подходящи позиции. Съществуващите елементи са запазени.';

  @override
  String get schemeLimits =>
      'Достигнат е лимитът за тази предварителна схема. Нужен е ръчен преглед на останалите участъци.';

  @override
  String get schemePreliminary =>
      'Автоматичните размери отчитат свободния стенен участък и предварителните проверки за натиск/продънване. Избраните сечения са начални размери при включена адаптация. Размерите, пътят на товарите и армировката изискват потвърждение с конструктивен модел.';

  @override
  String get schemeLegend =>
      'Сиво: съществуващи · Синьо: плочи · Зелено: нови колони · Оранжево: нови шайби · Червено: отвори';

  @override
  String get schemeUnresolved =>
      'Области без шайби и в двете основни направления';

  @override
  String get schemeRejected => 'Отхвърлени кандидати';

  @override
  String get schemeReport => 'Подробна оценка';

  @override
  String get schemeInvalidOptions =>
      'Въведете положителни размери и стъпки. Целевата стъпка трябва да е поне минималната, а максималната шайба — поне началната дължина.';

  @override
  String get schemeStale =>
      'Проектът е променен. Отворете нов преглед преди приемане.';

  @override
  String get schemeComparison => 'Преди → след';

  @override
  String get schemeFresh =>
      'Приемат се само новите обекти. Ръчните елементи и приетите редакции се запазват.';

  @override
  String get schemePairedWalls =>
      'Предпочитай разпределени шайби по двете направления';

  @override
  String get schemeGenerousDensity =>
      'Допълнителна плътност на опорите (по избор)';

  @override
  String get toggleGroundFoundations => 'Показване на основи (±0.00)';

  @override
  String get schemeVariant => 'Вариант';

  @override
  String get schemeNoAlternative =>
      'Не е намерен нов различен вариант в текущото търсене. Променете отстоянията или опитайте отново.';

  @override
  String get schemeCoverage =>
      'Червени точки: разстояние над половината от целевата стъпка / максимално разстояние до опора';

  @override
  String get schemeEurocodeScope =>
      'Геометрична предварителна проверка. Разстоянието до опора не е изчислен отвор или провисване. За проверка по EC2 са нужни статическа схема, товари, материали и армировка; докладът за EC8 съдържа само предварителни показатели.';

  @override
  String get schemeSpanUnknown => 'Подпорното разстояние е неопределено';

  @override
  String get schemeSupportSpan =>
      'Критично подпорно разстояние (предварително)';

  @override
  String get schemeOpeningFallback =>
      'Лилаво: резервни колони във врати/прозорци — проверете отвора';

  @override
  String get schemeAdaptiveSizes =>
      'Адаптирай сеченията към стените и предварителните проверки';

  @override
  String get schemeWallDensity =>
      'Площ на свързаните шайби / нетна етажна площ (ориентир 1%)';

  @override
  String get schemeWallDeficit =>
      'Оставащ недостиг на площ на шайбите — ограничения на разполагането';

  @override
  String get schemeResizedColumns => 'Колони с адаптирани сечения';

  @override
  String get schemeSizingReview =>
      'Сечения за преглед: натоварване или продънване над предварителната цел';

  @override
  String get schemePlacementReasons => 'Отхвърлени позиции';

  @override
  String get schemeWallConstraint => 'побиране в стена';

  @override
  String get schemeSlabConstraint => 'плоча / отвор';

  @override
  String get schemeSpacingConstraint => 'отстояние / застъпване';

  @override
  String get schemeMaxWallLength => 'Макс. дължина на нова шайба (m)';

  @override
  String get schemeWallSections => 'Шайби — дебелина × дължина';

  @override
  String schemeContinueLower(String level) {
    return 'Продължаване на схемата от кота $level. Позициите и сеченията се запазват. Нерешените разстояния и недостигът на шайби изискват преработка на долната схема.';
  }

  @override
  String get schemeContinuityReview =>
      'Има ръчно поставени опори, които не съвпадат със схемата отдолу. Прегледайте вертикалната непрекъснатост.';

  @override
  String schemeBlockedContinuations(int count) {
    return 'Опори, които не могат да се продължат: $count. Червените точки показват местата за преглед.';
  }

  @override
  String spanFeedbackCount(int count) {
    return 'Проблемни връзки: $count';
  }

  @override
  String get spanFeedbackScope => 'Предварително · по зададената дебелина';

  @override
  String spanFeedbackUnknown(int count) {
    return 'Връзки без валидна дебелина: $count';
  }

  @override
  String get bimClearStructure => 'Изчисти конструкцията — всички етажи';

  @override
  String bimClearStructureConfirm(int count) {
    return 'Ще бъдат изтрити $count колони и шайби от всички етажи. Плочите, гредите и осите се запазват. Действието може да се върне с Undo.';
  }

  @override
  String bimDeleteStoreyConfirm(String level) {
    return 'Изтриване на етаж $level и неговите конструктивни елементи?';
  }

  @override
  String bimUnderlayReviewNeeded(String levels) {
    return 'Данните на подложката са променени на $levels. Провери запазените конструктивни елементи и отвори.';
  }

  @override
  String bimFloorSlabReference(String level, String owner) {
    return 'Подова плоча на $level — таван на етажа $owner';
  }

  @override
  String get bimEditFloorSlab => 'Редактирай плочата';

  @override
  String schemeSearchSummary(int layouts, int changes, int evaluations) {
    return 'Сравнени схеми: $layouts · приети промени: $changes · оценки: $evaluations';
  }

  @override
  String schemeFieldSummary(int count, int review) {
    return 'Затворени полета: $count · за преглед: $review';
  }

  @override
  String get schemeUnresolvedFieldArea =>
      'Площ с неустановено подпиране на полетата';

  @override
  String get schemeOpeningSupportReview =>
      'Подпиране около отвори: точки за преглед';

  @override
  String get schemeBoundarySupportReview =>
      'Конзоли или неустановено подпиране по ръба';

  @override
  String get schemeContinuityIssues => 'Проблеми с вертикалната непрекъснатост';

  @override
  String get schemeConcreteVolume => 'Обем бетон на опорите';

  @override
  String get schemeBalanceIndex =>
      'Предварителен индекс за усукване (по-нисък е по-добре)';

  @override
  String get schemeNoWallConstraint => 'Няма подходяща стена';

  @override
  String get schemeCollisionConstraint => 'Колизия на сечения';

  @override
  String get schemeColumnSpacingConstraint => 'Стъпка между колони';

  @override
  String get schemeWallSpacingConstraint => 'Стъпка между шайби';

  @override
  String get schemeBudgetConstraint => 'Бюджет за разполагане';

  @override
  String get schemeLimitInput => 'Лимит на входните данни';

  @override
  String get schemeLimitSampling => 'Лимит на геометричните проби';

  @override
  String get schemeLimitJunctions => 'Лимит на стенните възли';

  @override
  String get schemeLimitElements => 'Лимит на броя опори';

  @override
  String get schemeLimitFields => 'Лимит на топологията на полетата';

  @override
  String get schemeLimitOptimization =>
      'Достигнат е бюджетът за локално търсене; оптималност не е установена';

  @override
  String get schemeStageCore => 'Ядро';

  @override
  String get schemeStageWalls => 'Разпределени шайби';

  @override
  String get schemeStageColumns => 'Колонни възли';

  @override
  String get schemeStageCoverage => 'Покритие';

  @override
  String get schemeStageRepair => 'Поправка на полетата';

  @override
  String get schemeStageOpenings => 'Преглед на архитектурните отвори';

  @override
  String get schemePunchingGeometryReview =>
      'Геометрията за продънване или прехвърлянето на товара към гредите изисква преглед';

  @override
  String get schemeInteriorColumn => 'Вътрешна колона';

  @override
  String get schemeEdgeColumn => 'Крайна колона';

  @override
  String get schemeCornerColumn => 'Ъглова колона';

  @override
  String get schemeUnknownColumnPosition =>
      'Неустановено положение на колоната';

  @override
  String get schemeSearchNoImprovement =>
      'Търсенето запази най-добрия оценен начален вариант';

  @override
  String get schemeMinWallSpacing => 'Мин. стъпка между успоредни шайби (m)';

  @override
  String get schemeUnavailableChecks => 'Неустановени проверки';

  @override
  String get schemeSeedDensityConstraint => 'Пропуснати в по-редкия вариант';

  @override
  String get floorSlabTitle => 'Подова плоча на тази кота';

  @override
  String floorSlabContext(String level) {
    return 'Под на кота $level · редакция на нейната кота';
  }

  @override
  String get floorSlabLevelHint =>
      'Плочата принадлежи на тази кота и се показва като таван на непосредствено по-ниската кота.';

  @override
  String bimCeilingSlabReference(String owner) {
    return 'Таванна плоча · под на кота $owner';
  }

  @override
  String gridAxisSourceLevels(String levels) {
    return 'Коти: $levels';
  }

  @override
  String get staircaseSetupTitle => 'Стълбища по нива';

  @override
  String get staircaseSetupHint =>
      'Задайте началото и последното ниво на пристигане на всяко стълбище. Очертайте зоната за преминаване по нивата и отвора в подовете на пристигане. Началният под и покривът могат да останат плътни.';

  @override
  String get staircaseNoStairs => 'Сградата няма стълбища';

  @override
  String get staircaseAdd => 'Добави стълбище';

  @override
  String get staircaseStart => 'Начално ниво';

  @override
  String get staircaseEnd => 'Последно ниво на пристигане';

  @override
  String get staircaseZone => 'Зона за преминаване';

  @override
  String get staircaseZoneHint =>
      'Очертайте рамената, площадките и прохода. Полигонът запазва място за стълбата и не изрязва плочата. Затворете полигона, за да го запазите.';

  @override
  String get staircaseDrawZone => 'Очертай зона';

  @override
  String get staircaseDrawOpening => 'Очертай отвор в пода';

  @override
  String get staircaseDetect => 'Открий стълбище';

  @override
  String get staircaseReviewMissing =>
      'Проверете нивата на стълбищата преди генериране на опори.';

  @override
  String get staircaseScopeMissing =>
      'Проверете началото и последното ниво на пристигане.';

  @override
  String get staircaseZoneMissing =>
      'Липсва или е невалидна зоната за преминаване';

  @override
  String get staircaseOpeningMissing =>
      'Липсва съответстващ стълбищен отвор в пода на пристигане';

  @override
  String get staircaseOpeningReady => 'Отворът в пода е намерен';

  @override
  String get staircaseZoneReady => 'Зоната е очертана';

  @override
  String get staircaseDetectionTitle => 'Предложения за стълбище';

  @override
  String get staircaseDetectionHint =>
      'Повтарящите се линии подсказват рамена, но не определят точния отвор в плочата. Прегледайте геометрията и очертайте отвора на етажа на пристигане.';

  @override
  String get staircaseDetectionEmpty =>
      'Не е намерена надеждна поредица от стъпала. Очертайте зоната ръчно или проверете долния етаж.';

  @override
  String get staircaseUseZone => 'Приеми като зона за преминаване';

  @override
  String get staircaseDetectionPartial =>
      'Предложение за рамо; проверете площадките и прохода';

  @override
  String get staircaseLimit =>
      'Чертежът е твърде голям за пълно геометрично търсене. Използвайте ръчно очертаване.';

  @override
  String get staircaseInvalidZone =>
      'Полигонът за преминаване е невалиден. Коригирайте точките.';

  @override
  String get staircaseWinder => 'Завиващо рамо';

  @override
  String staircaseEvidenceFromLevel(String level) {
    return 'Стъпала от $level; съпоставете с този етаж.';
  }

  @override
  String get staircaseSupportConflict =>
      'Съществуващи опори навлизат в зоната на стълбата. Преместете ги или коригирайте зоната.';

  @override
  String staircaseCloseZone(int count) {
    return 'Запази зоната ($count точки)';
  }

  @override
  String get staircaseUseOpening => 'Прегледай контура на отвора';

  @override
  String staircaseArms(int count) {
    return '$count рамена';
  }

  @override
  String get architectStudio => 'Architect Studio';

  @override
  String get architectStudioSubtitle => '3D Идеен проект, стени, врати и етажи';

  @override
  String get architectNewProject => 'Нов проект';

  @override
  String get architectProjectName => 'Име на проект';

  @override
  String get architectProjectNameHint => 'напр. Вила Алфа';

  @override
  String get architectUnits => 'Мерни единици';

  @override
  String get architectUnitMeters => 'Метри (m)';

  @override
  String get architectUnitCm => 'Сантиметри (cm)';

  @override
  String get architectStoreys => 'Етажност';

  @override
  String get architectStoreyCount => 'Брой етажи';

  @override
  String get architectStoreyHeight => 'Етажна височина (m)';

  @override
  String get architectGroundHeight => 'Височина на партер (m)';

  @override
  String get architectDynamicGridAxes => 'Динамични координатни оси';

  @override
  String get architectGridAxesX => 'Оси по X';

  @override
  String get architectGridAxesY => 'Оси по Y';

  @override
  String get architectGridSpacingX => 'Разстояние X (m)';

  @override
  String get architectGridSpacingY => 'Разстояние Y (m)';

  @override
  String get architectCategoryPlan => 'План';

  @override
  String get architectCategoryBuild => 'Сграда';

  @override
  String get architectCategoryDrawing => '2D';

  @override
  String get architectToolCategories => 'Категории';

  @override
  String get architectToolSelect => 'Избор';

  @override
  String get architectToolWall => 'Стена';

  @override
  String get architectToolDoor => 'Врата';

  @override
  String get architectToolMeasure => 'Измерване';

  @override
  String get architectWallThickness => 'Деб.';

  @override
  String get architectWallSingle => 'Една';

  @override
  String get architectWallChained => 'Свързани';

  @override
  String get architectFinishChained => 'Край';

  @override
  String get architectDoorWidth => 'Шир.';

  @override
  String get architectDoorHeight => 'Вис.';

  @override
  String get architectDoorSill => 'Праг (h)';

  @override
  String get architectDoorHingeLeft => 'Лява';

  @override
  String get architectDoorHingeRight => 'Дясна';

  @override
  String get architectDoorSwingIn => 'Навътре';

  @override
  String get architectDoorSwingOut => 'Навън';

  @override
  String get architectDoorSelectWallPrompt =>
      'Докоснете стена, за да поставите вратата';

  @override
  String get architectDoorSpecId => 'Марка (ID)';

  @override
  String get architectDoorHingeSide => 'Панти';

  @override
  String get architectDoorSwingDirection => 'Отваряне';

  @override
  String get architectDoorFlipSwing => 'Обръщане навътре/навън';

  @override
  String get architectDoorFlipHinge => 'Обръщане на пантите (лява/дясна)';

  @override
  String get architectWallDrawPrompt =>
      'Докоснете за начало, докоснете отново за край на стената';

  @override
  String get architectView2D => '2D План';

  @override
  String get architectView3D => '3D Модел';

  @override
  String get architectResetView => 'Центрирай';

  @override
  String get architectCreateProject => 'Създай проект';

  @override
  String get architectToolZone => 'Помещения';

  @override
  String get architectToolApartment => 'Апартаменти';

  @override
  String get architectZoneDragPrompt => 'Изтеглете с влачене за нова зона';

  @override
  String get architectZoneDrawPrompt => 'Точки → затвори';

  @override
  String get architectZoneTapFirstPoint =>
      'Докоснете за поставяне на първа точка (1)';

  @override
  String architectZoneNextPointPrompt(int count) {
    return 'Точка $count: Докоснете за следваща точка или изберете 1 за затваряне';
  }

  @override
  String get architectZoneClose => 'Готово';

  @override
  String get architectZoneUndoPoint => 'Отмени точка';

  @override
  String get architectZoneCancelDraft => 'Отказ';

  @override
  String get architectZonePointSnapStart => 'Затваряне на зона (1-ва точка)';

  @override
  String get architectZoneSelfIntersectError =>
      'Невалиден полигон с пресичащи се страни';

  @override
  String get architectZoneMinPointsError => 'Зоната трябва да има поне 3 точки';

  @override
  String architectZoneExtrudeOffset(String dist) {
    return 'Изтеглена отсечка: $dist m';
  }

  @override
  String architectZoneCleaned(int count) {
    return 'Премахнати $count излишни / сираци точки';
  }

  @override
  String architectZonePointsCount(int count) {
    return 'Точки: $count';
  }

  @override
  String get architectZoneAlignH => 'Изправена 0°';

  @override
  String get architectZoneAlignV => 'Изправена 90°';

  @override
  String architectZoneCreated(String name, String area) {
    return 'Зона $name ($area m²) създадена';
  }

  @override
  String get architectZoneDeleted => 'Зоната е изтрита';

  @override
  String get architectZoneMerged => 'Точките са обединени';

  @override
  String get architectZoneProperties => 'Свойства на зоната';

  @override
  String get architectZoneName => 'Име на помещение';

  @override
  String get architectZoneCategory => 'Категория';

  @override
  String get architectZoneTargetArea => 'Целева площ';

  @override
  String get architectZoneAreaLabel => 'Площ';

  @override
  String get architectZonePerimeterLabel => 'Периметър';

  @override
  String get architectDeleteZone => 'Изтрий зона';

  @override
  String get architectZoneAutoAlign => 'Изправи ъгли (90°)';

  @override
  String get architectZoneUndoAlign => 'Откажи изправянето';

  @override
  String get architectZoneAutoAlignSuccess => 'Ъглите са изправени на 90°';

  @override
  String get architectZoneRotate => 'Ротация';

  @override
  String get architectZoneMove => 'Премести зона';

  @override
  String get architectZoneOffset => 'Отместване';

  @override
  String get architectZoneSave => 'Запази';

  @override
  String get architectZoneCancel => 'Откажи';

  @override
  String get architectZoneEditMode => 'Корекция на зона';

  @override
  String get architectZoneUndoAction => 'Отмени';

  @override
  String get architectZoneRedoAction => 'Повтори';

  @override
  String architectZoneMovedDistance(String dist) {
    return 'Преместено: $dist м';
  }

  @override
  String get architectZoneQuickRect => 'Правоъгълник';

  @override
  String get architectZoneQuickPoly => 'Свободен полигон';

  @override
  String get architectZoneNumber => '№ на помещение';

  @override
  String get architectZoneNumberPrompt => '№';

  @override
  String get architectZoneFinishes => 'Финишни покрития';

  @override
  String get architectZoneFloorFinish => 'Под / Настилка';

  @override
  String get architectZoneWallFinish => 'Стени';

  @override
  String get architectZoneCeilingFinish => 'Таван';

  @override
  String get architectZoneClearHeight => 'Светла височина (m)';

  @override
  String get architectZoneBoundaryAuto => 'Динамични граници';

  @override
  String get architectZoneBoundaryAutoDesc =>
      'Динамично изменяне при промяна на стените';

  @override
  String get architectZoneBoundaryManual => 'Ръчна корекция';

  @override
  String get architectZoneBoundaryManualDesc =>
      'Фиксирани граници без динамично изменяне';

  @override
  String get architectZoneModeAuto => 'Авто';

  @override
  String get architectZoneModeManual => 'Ръчна';

  @override
  String get architectZoneAutoPrompt =>
      'Кликнете в готово помещение за автоматично разпознаване';

  @override
  String get architectZoneAutoFailed =>
      'Помещението не е напълно затворено от стени';

  @override
  String get architectZoneMergeDialogTitle => 'Обединяване на помещения';

  @override
  String architectZoneMergeDialogMessage(String zoneA, String zoneB) {
    return 'Стената между \"$zoneA\" и \"$zoneB\" беше премахната. Желаете ли да ги обедините в едно общо помещение?';
  }

  @override
  String get architectZoneMergeConfirm => 'Обедини';

  @override
  String get architectZoneMergeKeepSeparate => 'Запази отделни';

  @override
  String architectZoneMergedSuccess(String name) {
    return 'Помещенията са обединени в $name';
  }

  @override
  String get architectZoneScheduleTitle => 'Таблица на помещенията';

  @override
  String get architectZoneScheduleTotalArea => 'Обща чиста площ';

  @override
  String get architectZoneScheduleRoomCount => 'Брой помещения';

  @override
  String get architectZoneSchedulePlaceOnDrawing => 'Постави на чертежа';

  @override
  String get architectZoneScheduleRemoveFromDrawing => 'Премахни от чертежа';

  @override
  String get architectZoneScheduleTablePlaced =>
      'Таблицата е поставена на чертежа';

  @override
  String get architectZoneScheduleCopy => 'Копирай таблица';

  @override
  String get architectZoneScheduleCopied =>
      'Таблицата на помещенията е копирана';

  @override
  String get architectZoneScheduleNoRooms =>
      'Няма създадени зони в текущия етаж';

  @override
  String get architectZoneScheduleColNo => '№';

  @override
  String get architectZoneScheduleColName => 'Помещение';

  @override
  String get architectZoneScheduleColArea => 'Площ (m²)';

  @override
  String get architectZoneScheduleColPerimeter => 'Обик. (m)';

  @override
  String get architectZoneScheduleColFloor => 'Под';

  @override
  String get architectZoneScheduleColWalls => 'Стени';

  @override
  String get architectZoneScheduleColCeiling => 'Таван';

  @override
  String get architectZoneScheduleColHeight => 'H (m)';

  @override
  String get architectToolZoneTable => 'Таблица зони';

  @override
  String get architectToolZoneTableTooltip =>
      'Поставяне на таблица с помещенията върху чертежа';

  @override
  String get architectZoneTableBarTitle => 'Таблица на помещенията';

  @override
  String get architectZoneTableBarHint =>
      'Кликнете върху чертежа, за да поставите таблицата';

  @override
  String get architectZoneTableBarMoveHint =>
      'Влачете таблицата по чертежа за преместване';

  @override
  String get architectZoneTablePlaced => 'Таблицата е поставена върху чертежа';

  @override
  String get architectZoneTableRemoved => 'Таблицата е премахната от чертежа';

  @override
  String get architectZoneTableRemove => 'Премахни таблица';

  @override
  String get architectZoneTableBackToZones => 'Към помещенията';

  @override
  String get architectZoneTableActionPlace => 'Постави таблица';

  @override
  String get architectZoneTableConfirmPlacement => 'Потвърди поставянето';

  @override
  String get architectZoneTableCancelPlacement => 'Откажи поставянето';

  @override
  String get architectZoneTablePendingHint =>
      'Докоснете за преместване, или потвърдете със зеленото тикче';

  @override
  String get architectZoneContextMenu => 'Опции за помещението';

  @override
  String get architectZoneEditContour => 'Редакция';

  @override
  String get architectZonePresetsDialogTitle => 'Помещения';

  @override
  String get architectZonePresetsDialogSubtitle =>
      'Име и настилки по подразбиране за всяка категория';

  @override
  String get architectZonePresetsResetCategory =>
      'Възстанови стандартните за категорията';

  @override
  String get architectZonePresetsResetAll => 'Нулирай всички';

  @override
  String get architectZonePresetsSaved => 'Видовете помещения са запазени';

  @override
  String get architectZonePresetsTooltip =>
      'Предефиниране на видове помещения и настилки';

  @override
  String get architectZoneFloorLaminate => 'Ламинат';

  @override
  String get architectZoneFloorGranite => 'Гранитогрес';

  @override
  String get architectZoneFloorTerracotta => 'Теракота';

  @override
  String get architectZoneFloorParquet => 'Паркет';

  @override
  String get architectZoneFloorCarpet => 'Мокет';

  @override
  String get architectZoneFloorConcrete => 'Шлайфан бетон';

  @override
  String get architectZoneWallLatex => 'Латекс';

  @override
  String get architectZoneWallFaience => 'Фаянс';

  @override
  String get architectZoneWallPlaster => 'Декор. мазилка';

  @override
  String get architectZoneWallWallpaper => 'Тапети';

  @override
  String get architectZoneWallExposedBrick => 'Видима тухла';

  @override
  String get architectZoneCeilingLatex => 'Латекс';

  @override
  String get architectZoneCeilingGypsum => 'Гипсокартон';

  @override
  String get architectZoneCeilingSuspended => 'Окачен таван';

  @override
  String get architectZoneCeilingConcrete => 'Видим бетон';

  @override
  String get staircaseAutoGenerate => 'Генерирай отвори за стълби';

  @override
  String staircaseAutoAdded(int count) {
    return 'Добавени отвори за стълби: $count';
  }

  @override
  String get staircaseAutoExisting => 'Отворите за стълби вече са поставени.';

  @override
  String get staircaseAutoNotFound =>
      'Не е открит отвор. Очертай го с инструмента „Стълбище“.';

  @override
  String staircaseAutoMissing(String levels) {
    return 'Липсва отвор за стълби на кота $levels.';
  }

  @override
  String get bimToolGroupUnderlay => 'Подложка';

  @override
  String get bimToolGroupStructure => 'Конструкция';

  @override
  String get bimToolGroupChecks => 'Проверки';

  @override
  String get bimGenerateSupportsAction => 'Генерирай колони и шайби';

  @override
  String get bimSupportSpacingAction => 'Разстояния';

  @override
  String get architectToolAxis => 'Оси';

  @override
  String get architectAxisDrawPrompt =>
      'Докоснете начало и край за нова осова линия';

  @override
  String get architectAxesResequenced => 'Осите са преномерирани успешно';

  @override
  String get architectAxesAligned => 'Осите са подравнени';

  @override
  String get architectAxisAligned => 'Оста е подравнена спрямо успоредните оси';

  @override
  String architectAxisRenamed(String name) {
    return 'Оста е преименувана на $name';
  }

  @override
  String get resequenceGridAxesAction => 'Преномерирай осите';

  @override
  String get alignGridAxesAction => 'Подравни осите';

  @override
  String get alignGridAxisAction => 'Подравни';

  @override
  String get architectAxisOrientationV => 'Вертикална';

  @override
  String get architectAxisOrientationH => 'Хоризонтална';

  @override
  String get architectAxisDeleted => 'Оста е изтрита';

  @override
  String get architectAxisMoved => 'Оста е преместена';

  @override
  String get architectDebugLogs => 'Диагностичен лог';

  @override
  String get architectClearLogs => 'Изчисти';

  @override
  String get architectCopyLogs => 'Копирай';

  @override
  String get architectNoLogs => 'Няма записани логове';

  @override
  String architectDoorPlaced(String specId, int width, int height) {
    return 'Врата $specId ($width/$height) поставена';
  }

  @override
  String get bimProjectType => 'Тип на проекта';

  @override
  String get bimProjectStructural => 'Конструктивен BiM';

  @override
  String get bimProjectArchitectural => 'Архитектурен BiM';

  @override
  String get bimProjectStructuralDesc =>
      'Носещи елементи, колони, греди, шайби, плочи, сеизмичен анализ и носимоспособност';

  @override
  String get bimProjectArchitecturalDesc =>
      'Стени, врати, прозорци, помещения, стълби, пълно архитектурно чертане';

  @override
  String get bimProjectFilterAll => 'Всички';

  @override
  String get bimProjectFilterStructural => 'Конструктивни';

  @override
  String get bimProjectFilterArchitectural => 'Архитектурни';

  @override
  String get architectToolWindow => 'Прозорец';

  @override
  String get architectToolColumn => 'Колона';

  @override
  String get architectToolBeam => 'Греда';

  @override
  String get architectToolSlab => 'Плоча';

  @override
  String get architectToolOpening => 'Отвор';

  @override
  String get architectToolStair => 'Стълби';

  @override
  String get architectToolDimension => 'Размери';

  @override
  String get architectToolLevel => 'Кота';

  @override
  String get architectToolText => 'Текст';

  @override
  String get architectToolCadLine => 'Линия';

  @override
  String get architectToolPolyline => 'Полилиния';

  @override
  String get architectPolylineHint =>
      'Чертае свързани отсечки като един обект. Изберете го и преместете връх или изнесената му точка, за да промените формата.';

  @override
  String get architectToolCadRect => 'Правоъгълник';

  @override
  String get architectToolCadCircle => 'Окръжност';

  @override
  String get architectToolCadArc => 'Дъга';

  @override
  String get architectToolMask => 'Маска';

  @override
  String get architectToolLeader => 'Показалец със стрелка';

  @override
  String get architectToolSpline => 'Сплайн';

  @override
  String get architectToolCadEllipse => 'Елипса';

  @override
  String get architectToolRoofSlope => 'Наклон на покрив';

  @override
  String get architectLineStartCap => 'Начален елемент';

  @override
  String get architectLineEndCap => 'Краен елемент';

  @override
  String get architectLineCapNone => 'Без';

  @override
  String get architectLineCapArrowFilled => 'Плътна стрелка';

  @override
  String get architectLineCapArrowOpen => 'Отворена стрелка';

  @override
  String get architectLineCapDotFilled => 'Плътна точка';

  @override
  String get architectLineCapDotOpen => 'Отворена точка';

  @override
  String get architectLineCapTick => 'Архитектурен наклон';

  @override
  String get architectLineCapSize => 'Размер на завършека';

  @override
  String get architectLineCurved => 'Извита линия';

  @override
  String get architectLineCurveHint => 'Извиване на линията в дъга';

  @override
  String get architectMaskBorder => 'Рамка на маската';

  @override
  String get architectMaskBorderShow => 'Показване на рамка';

  @override
  String get architectPolylineModeArc => 'Сегмент дъга';

  @override
  String get architectPolylineModeLine => 'Линеен сегмент';

  @override
  String get architectPolylineClose => 'Затвори контура';

  @override
  String get architectPolylineWidth => 'Дебелина';

  @override
  String get architectRoofSlopeFormat => 'Формат на наклона';

  @override
  String get architectRoofSlopePercent => 'Процент (%)';

  @override
  String get architectRoofSlopeDegree => 'Градуси (°)';

  @override
  String get architectRoofSlopeBoth => 'Двете (° и %)';

  @override
  String get architectRoofSlopeReverse => 'Обръщане на посоката';

  @override
  String get architectRoofSlopeDownslope => 'По наклона (надолу)';

  @override
  String get architectRoofSlopeUpslope => 'Срещу наклона (нагоре)';

  @override
  String get architectRoofSlopeHint =>
      'Щракнете върху покривен скат или алея, за да поставите стрелка за наклон';

  @override
  String get architectEllipseMajorRadius => 'Голям радиус';

  @override
  String get architectEllipseMinorRadius => 'Малък радиус';

  @override
  String get architectEllipseArc => 'Елиптична дъга';

  @override
  String get architectLeaderNote => 'Бележка';

  @override
  String get architectLeaderPrompt => 'Въведете текст на бележката';

  @override
  String get architectWindowWidth => 'Шир.';

  @override
  String get architectOpeningWidthShort => 'Ш';

  @override
  String get architectOpeningHeightShort => 'В';

  @override
  String get architectOpeningSillShort => 'ПК';

  @override
  String get architectOpeningCasingTitle => 'Обрамчване';

  @override
  String get architectOpeningCasingWidth => 'Ширина';

  @override
  String get architectOpeningCasingThickness => 'Дебелина';

  @override
  String get architectOpeningCasingLeft => 'Ляво';

  @override
  String get architectOpeningCasingRight => 'Дясно';

  @override
  String get architectOpeningCasingBottom => 'Долу';

  @override
  String get architectOpeningCasingExtension => 'Под прозореца';

  @override
  String get architectWindowHeight => 'Височина';

  @override
  String get architectWindowSill => 'Подпр.';

  @override
  String get architectWindowFlipSide => 'Обръщане на външна/вътрешна страна';

  @override
  String get architectColumnShape => 'Форма';

  @override
  String get architectColumnRect => 'Правоъг.';

  @override
  String get architectColumnCircle => 'Кръгла';

  @override
  String get architectColumnSize => 'Размер';

  @override
  String get architectColumnBaseOffset => 'h от котата';

  @override
  String get architectBeamSize => 'Размер';

  @override
  String get architectStairWidth => 'Шир.';

  @override
  String get architectStairSteps => 'Стъпала';

  @override
  String get architectOpeningType => 'Тип';

  @override
  String get architectOpeningShaft => 'Шахта';

  @override
  String get architectOpeningVoid => 'Плоча';

  @override
  String get architectLevelElevation => 'Фасада / разрез';

  @override
  String get architectAnnotationText => 'Текст';

  @override
  String get architectUnderlayToggle => 'CAD Подложка';

  @override
  String architectWindowPlaced(String specId, int width, int height) {
    return 'Прозорец $specId ($width/$height) поставен';
  }

  @override
  String architectColumnPlaced(String label) {
    return 'Колона $label поставена';
  }

  @override
  String get architectBeamPlaced => 'Греда поставена';

  @override
  String get architectStairPlaced => 'Стълбище поставено';

  @override
  String get architectOpeningPlaced => 'Отвор поставен';

  @override
  String get architectDimensionPlaced => 'Размерна линия поставена';

  @override
  String get architectLevelPlaced => 'Нивова кота поставена';

  @override
  String get architectAnnotationPlaced => 'Анотация поставена';

  @override
  String get architectCadShapePlaced => 'CAD фигура поставена';

  @override
  String get architectCategoryStructure => 'Конструкция';

  @override
  String get architectCategorySpaces => 'Пространства';

  @override
  String get architectCategoryAnnotations => 'Коти и текст';

  @override
  String get architectCategoryCad => 'CAD Чертане';

  @override
  String selectedElement(String id) {
    return 'Избран: $id';
  }

  @override
  String get architectWizardTitle => 'Нов архитектурен проект';

  @override
  String get architectWizardSubtitle => 'Бърз параметричен стартов магьосник';

  @override
  String get architectWizardSectionStoreys => 'Етажи и височини';

  @override
  String get architectWizardSectionGrid => 'Координатна мрежа (Оси)';

  @override
  String get architectWizardSectionWalls => 'Типове стени и парапет';

  @override
  String get architectWizardParapetTitle => 'Балконен парапет (борд 12 cm)';

  @override
  String architectWizardParapetHeightInfo(String height, String level) {
    return 'Нормативна височина: $height m ($level)';
  }

  @override
  String get architectWizardParapetUnder5 => 'до 5-ти етаж';

  @override
  String get architectWizardParapetOver5 => 'над 5-ти етаж / >20m';

  @override
  String get architectWizardParapetFinishCap => 'С предпазна шапка';

  @override
  String get architectWizardParapetFinishPipe =>
      'С метална тръба на колонки (+15 cm)';

  @override
  String get architectWizardCreateAction => 'Създай проект и започни';

  @override
  String get wallTypeExt25Eps12 => 'Външна 25+12 EPS (37 cm)';

  @override
  String get wallTypeInt12Partition => 'Преградна 12 cm';

  @override
  String get wallTypeExt25Brick => 'Тухла 25 cm (без изолация)';

  @override
  String get wallTypeParapet12 => 'Борд 12 cm';

  @override
  String get architectDefaultProjectName => 'Архитектурен проект';

  @override
  String architectStoreyCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count етажа',
      one: '1 етаж',
    );
    return '$_temp0';
  }

  @override
  String get architectLaunchWizard => 'Стартирай с Архитектурен магьосник';

  @override
  String get architectUnitMm => 'Милиметри (mm)';

  @override
  String get architectUnitFeet => 'Футове (ft)';

  @override
  String get architectUnitInches => 'Инчове (in)';

  @override
  String get architectUnitSystem => 'Система от мерни единици';

  @override
  String get architectUnitSystemMetric => 'Метрична (m, cm, mm)';

  @override
  String get architectUnitSystemImperial => 'Имперска (ft, in)';

  @override
  String get architectWizardStep1 => '1. Единици';

  @override
  String get architectWizardStep2 => '2. Оси';

  @override
  String get architectWizardStep3 => '3. Етажи';

  @override
  String get architectWizardStep1Subtitle => 'Име на проект и мерни единици';

  @override
  String get architectWizardStep2Subtitle => 'Оси и разстояния';

  @override
  String get architectWizardStep3Subtitle => 'Коти и етажни височини';

  @override
  String get architectWizardNext => 'Напред';

  @override
  String get architectWizardBack => 'Назад';

  @override
  String get architectWallCore => 'Основна дебелина';

  @override
  String get architectWallInsulation => 'Топлоизолация EPS';

  @override
  String architectWallTotalThickness(String thickness) {
    return 'Общо: $thickness';
  }

  @override
  String get architectParapetCurb => 'Дебелина борд';

  @override
  String get architectParapetHeightLabel => 'Височина';

  @override
  String get architectWallLength => 'Размер';

  @override
  String get architectWallDirection => 'Посока';

  @override
  String get architectWallEnd => 'Край';

  @override
  String get architectWallContinue => 'Продължи';

  @override
  String get architectWallReferenceCenter => 'Ос';

  @override
  String get architectWallReferenceLeft => 'Ляво';

  @override
  String get architectWallReferenceRight => 'Дясно';

  @override
  String get architectWallInsertPoint => 'Точка';

  @override
  String architectWallEndpointValue(int endpoint, String distance) {
    return '$endpoint · $distance';
  }

  @override
  String get architectWallEndpointClearance => 'Край до ядро';

  @override
  String get architectMagnetHelp =>
      'Прилепване към стени, оси и точки от чертежа.';

  @override
  String get architectWallDraftHint => 'Задръж → точка · 2 пръста → мащаб';

  @override
  String get architectColumnPlacementHint =>
      'Задръж → постави · Тап → избор · X → отказ';

  @override
  String get architectEditHoldHint => 'Задръж → редакция · по-дълго → меню';

  @override
  String get architectNavigationHint =>
      'Плъзни за местене; посочи обект за редакция.';

  @override
  String get architectWallEditRejected => 'Отвор или твърде къса стена.';

  @override
  String get architectSaveFailed => 'Записът не успя. Проверете паметта.';

  @override
  String get architectWallExterior => 'Външна';

  @override
  String get architectWallPartition => 'Преградна';

  @override
  String get architectWallBrick => 'Тухла';

  @override
  String get architectWallConcrete => 'Бетон';

  @override
  String get architectWallParapet => 'Борд';

  @override
  String get architectWallReferenceInner => 'Вътре';

  @override
  String get architectWallReferenceOuter => 'Вън';

  @override
  String get architectWallFlipSide => 'Обърни външната страна';

  @override
  String get architectSelectionMulti => 'Много';

  @override
  String get architectSelectionMove => 'Премести';

  @override
  String get architectMoveFree => 'Свободно';

  @override
  String get architectMoveTransverse => 'Напречно';

  @override
  String get architectMoveOffset => 'Отстъп…';

  @override
  String get architectMoveStop => 'Спри';

  @override
  String get architectMoveHelp =>
      'Премести: свободно, напречно или с точен отстъп със знак.';

  @override
  String get architectSelectConnected => 'Свързани';

  @override
  String get architectSelectSimilar => 'По тип';

  @override
  String get architectSelectSimilarHelp =>
      'Избира всички елементи от избраните категории в активния етаж.';

  @override
  String get architectContextMenu => 'Меню';

  @override
  String architectSelectionCount(int count) {
    return '$count елемента';
  }

  @override
  String architectSelectionWallsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count стени',
      one: '1 стена',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionColumnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count колони',
      one: '1 колона',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionBeamsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count греди',
      one: '1 греда',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionSlabsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count плочи',
      one: '1 плоча',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionMixedSummary(int count, String details) {
    return '$count елемента: $details';
  }

  @override
  String get architectDeselect => 'Деселектирай';

  @override
  String get architectProperties => 'Свойства';

  @override
  String get architectWallExtend => 'Удължи';

  @override
  String get architectWallJoin => 'Свържи';

  @override
  String get architectOperationRejected => 'Не може тук.';

  @override
  String get architectPropertyHeight => 'Вис.';

  @override
  String get architectPropertyWidth => 'Шир.';

  @override
  String get architectPropertyDepth => 'Дълб.';

  @override
  String get architectPropertyThickness => 'Деб.';

  @override
  String get architectPropertyCore => 'Ядро';

  @override
  String get architectPropertyInsulation => 'Изол.';

  @override
  String get architectPropertyAngle => 'Ъгъл';

  @override
  String get architectPathwayEditAngle => 'Редактирай ъгъла';

  @override
  String get architectPathwayAngleConflict =>
      'Този ъгъл е несъвместим със съществуваща връзка или подравняване на алеите.';

  @override
  String get architectPropertySteps => 'Стъпала';

  @override
  String get architectPropertySill => 'hp';

  @override
  String get architectPropertyOffset => 'Отстъп';

  @override
  String get architectPropertyBaseOffset => 'Кота H';

  @override
  String get architectPropertyCutDisplay => 'Срез';

  @override
  String get architectCutDisplayAuto => 'Авто';

  @override
  String get architectCutDisplayProjected => 'Поглед';

  @override
  String get architectCutDisplayCut => 'Срязан';

  @override
  String get architectCutDisplayOverhead => 'Над срез';

  @override
  String get architectStoreyCutPlane => 'Разрез H';

  @override
  String get architectPropertySize => 'Размер';

  @override
  String get architectPropertyName => 'Име';

  @override
  String get architectWallExtendHint => 'Посочи цел';

  @override
  String get architectWallCut => 'Срежи';

  @override
  String get architectWallCutHint => 'Посочи участък между пресичания';

  @override
  String get architectWallDetach => 'Отдели';

  @override
  String get architectWallAttach => 'Свържи';

  @override
  String get architectWallAttachSelectSecond => 'Избери допряна стена';

  @override
  String get architectWallAttachSuccess => 'Стените са свързани';

  @override
  String get architectWallAttachIncompatible => 'Стените трябва да се допират';

  @override
  String get architectWallDetachSuccess => 'Стената е отделена';

  @override
  String get architectWallDetachPrompt => 'Отделяне на стена';

  @override
  String get architectOffsetDynamicDistance => 'Разстояние на отместване';

  @override
  String get architectWallMagnet => 'Магнит';

  @override
  String get architectWallAlign => 'Подравни';

  @override
  String get architectWallMirror => 'Обърни';

  @override
  String get architectWallSplit => 'Раздели';

  @override
  String get architectWallSplitHint => 'Срез: две точки през стените';

  @override
  String get architectWallSplitSurfaceHint =>
      'Кликнете за потвърждение на повърхността';

  @override
  String get architectWallSplitDirectionHint => 'Кликнете за посока на среза';

  @override
  String get architectWallSplitPromptPickFirst =>
      'Посочете първа точка на среза';

  @override
  String get architectWallSplitPromptPickSecond =>
      'Посочете втора точка на среза';

  @override
  String get architectWallSplitPromptPickSide =>
      'Кликнете от страната, която да остане селектирана';

  @override
  String get architectWallSplitPerpendicular => 'Перпендикуляр';

  @override
  String get architectWallSplitSide1 => 'Страна 1';

  @override
  String get architectWallSplitSide2 => 'Страна 2';

  @override
  String get architectWallSplitBoth => 'И двете';

  @override
  String get architectWallClearance => 'До ядро';

  @override
  String get architectGridNone => 'Без оси';

  @override
  String get architectGridCustom => 'Свободно';

  @override
  String architectGridBays(int x, int y) {
    return 'Полета $x × $y';
  }

  @override
  String get architectGridPickerHelp =>
      'Изтегли за брой полета. Осите във всяка посока са с една повече. Докосни размер върху мрежата за редакция.';

  @override
  String get architectGridFewer => 'По-малко полета';

  @override
  String get architectGridMore => 'Повече полета';

  @override
  String get architectWizardUnitsShort => 'Единици';

  @override
  String get architectWizardGridShort => 'Оси';

  @override
  String get architectWizardWallsShort => 'Стени';

  @override
  String get architectWizardTitleShort => 'Нов проект';

  @override
  String architectGridSpanLabel(String axes, String value) {
    return 'Междуосие $axes: $value';
  }

  @override
  String get architectGridParkingHelp => 'Паркинг';

  @override
  String get architectGridResidentialHelp => 'Жилищна схема';

  @override
  String get architectGridVillaHelp => 'Къща';

  @override
  String get architectGridModularHelp => 'Офис';

  @override
  String get architectGridNoneHelp => 'Без начални оси';

  @override
  String get architectRadius => 'Радиус';

  @override
  String get architectShapeWidth => 'Ширина';

  @override
  String get architectShapeHeight => 'Височина';

  @override
  String get architectFenestrationEditor => 'Редактор на дограма';

  @override
  String get architectFenestrationCreateNew => 'Създай нов';

  @override
  String get architectFenestrationEditStyle => 'Редактирай модел';

  @override
  String get architectFenestrationStyle => 'Модел на дограма';

  @override
  String get architectFenestrationSave => 'Запази в библиотека';

  @override
  String get architectFenestrationSaveSuccess =>
      'Моделът е запазен в библиотеката';

  @override
  String get architectFenestrationDelete => 'Изтрий от библиотеката';

  @override
  String get architectFenestrationDeleteSuccess =>
      'Моделът е изтрит от библиотеката';

  @override
  String architectFenestrationDeleteConfirm(String name) {
    return 'Изтриване на „$name“ от библиотеката?';
  }

  @override
  String get architectFenestrationLibrary => 'Библиотека дограма';

  @override
  String get architectFenestrationCasing => 'Обрамчване / Обшивка';

  @override
  String get architectFenestrationCasingWidth => 'Ширина на обрамчването';

  @override
  String get architectFenestrationCasingProjection => 'Издаване пред стената';

  @override
  String get architectFenestrationCasingPlacement => 'Позиция на обшивката';

  @override
  String get architectFenestrationCasingExterior => 'Външна (фасадна)';

  @override
  String get architectFenestrationCasingInterior => 'Вътрешна';

  @override
  String get architectFenestrationCasingBoth => 'Двустранно';

  @override
  String get architectFenestrationFrame5Chamber => '5-камерен профил (70 mm)';

  @override
  String get architectFenestrationFrameFaceWidth => 'Лицева ширина на каса';

  @override
  String get architectFenestrationGlazingDouble =>
      'Двуслоен стъклопакет (24 mm)';

  @override
  String get architectFenestrationGlazingThickness => 'Дебелина на стъклопакет';

  @override
  String get architectFenestrationSplitH => 'Хоризонтален делител';

  @override
  String get architectFenestrationSplitV => 'Вертикален делител';

  @override
  String get architectFenestrationRemoveSplit => 'Премахни делител';

  @override
  String get architectFenestrationPaneType => 'Тип на полето';

  @override
  String get architectFenestrationPaneFixed => 'Глухо (фиксно)';

  @override
  String get architectFenestrationPaneTurnLeft => 'Отваряемо наляво';

  @override
  String get architectFenestrationPaneTurnRight => 'Отваряемо надясно';

  @override
  String get architectFenestrationPaneTiltTurn => 'Двуосно отваряне';

  @override
  String get architectFenestrationPaneTopHopper => 'Горно падащо (фрамуга)';

  @override
  String get architectFenestrationPaneDoorLeaf => 'Вратно крило';

  @override
  String get architectFenestrationPaneSolidPanel => 'Плътен термопанел';

  @override
  String get architectFenestrationDimensions => 'Размери';

  @override
  String get architectFenestrationProfile => 'Профил и стъкло';

  @override
  String get architectFenestrationDivisions => 'Растер и полета';

  @override
  String get architectFenestrationPresets => 'Шаблони';

  @override
  String get architectFenestrationViewElevation => 'Фасаден изглед';

  @override
  String get architectFenestrationView3D => '3D Изглед';

  @override
  String get architectFenestrationViewPlan => 'План (2D)';

  @override
  String get architectFenestrationIncludeBottomCasing =>
      'Обрамчване и под прозореца';

  @override
  String get architectFenestrationWallContextHelp =>
      'Обрамчването ляга по външната стена и изолацията, без да реже зида';

  @override
  String get architectFenestrationApplyToProject => 'Приложи към проекта';

  @override
  String get architectFenestrationCustom => 'Потребителски';

  @override
  String get architectFenestrationPreset => 'Стандартен образец';

  @override
  String get architectFenestrationSelectStyle => 'Избор на модел дограма';

  @override
  String get architectFenestrationStep1 => '1. Рамка и растер';

  @override
  String get architectFenestrationStep2 => '2. Отваряемост';

  @override
  String get architectFenestrationStep3 => '3. Пълнеж и шпроси';

  @override
  String get architectFenestrationNextStep => 'Следваща стъпка';

  @override
  String get architectFenestrationPrevStep => 'Предишна стъпка';

  @override
  String get architectFenestrationMuntins => 'Шпроси (растер на стъклото)';

  @override
  String get architectFenestrationMuntinCols => 'Вертикални шпроси';

  @override
  String get architectFenestrationMuntinRows => 'Хоризонтални шпроси';

  @override
  String get architectFenestrationMuntinWidth => 'Широчина на шпросите';

  @override
  String get architectFenestrationMuntinNone => 'Без шпроси';

  @override
  String get architectFenestrationMuntinClassic => 'Класик 2х2';

  @override
  String get architectFenestrationMuntinVictorian => 'Растер 2х3';

  @override
  String get architectFenestrationMuntinGrid3x3 => 'Каре 3х3';

  @override
  String get architectFenestrationSashProfile => 'Вътрешна рамка на крилото';

  @override
  String get architectFenestrationExactDimension => 'Задай точен размер';

  @override
  String get architectFenestrationLeafWidth => 'Широчина на крилото';

  @override
  String get architectFenestrationLeafHeight => 'Височина на крилото';

  @override
  String get architectFenestrationInfillGlazing => 'Стъклопакет';

  @override
  String get architectFenestrationInfillSolid => 'Плътен термопанел';

  @override
  String get architectFenestrationAddTransom => 'Добави фрамуга (хор.)';

  @override
  String get architectFenestrationAddMullion => 'Добави делител (верт.)';

  @override
  String get architectFenestrationSelectedLeaf => 'Маркирано поле';

  @override
  String get architectFenestrationCasingColor => 'Цвят на обрамчването';

  @override
  String get architectFenestrationMountingPlane => 'Монтажна равнина';

  @override
  String get architectFenestrationMountingPlaneHelp =>
      'В средата на тухления зид с фасадни обрамчвания';

  @override
  String get architectFenestrationWithCasing => 'С обрамчване';

  @override
  String get architectRadialMove => 'Влачене';

  @override
  String get architectToolDrag => 'Влачене';

  @override
  String get architectToolDragDesc =>
      'Избери базова точка където и да е, после целева точка. Задръж за точно посочване над пръста.';

  @override
  String get architectDragPickBasePoint => 'Базова точка';

  @override
  String get architectDragPickTargetPoint => 'Целева точка';

  @override
  String get architectDragSuccess => 'Елементът е преместен успешно';

  @override
  String get snapAlignPoint1 => 'Подравняване с Точка 1';

  @override
  String get architectRadialEdit => 'Редакция';

  @override
  String get architectRadialDelete => 'Изтрий';

  @override
  String get architectRadialDuplicate => 'Дублирай';

  @override
  String get architectRadialRename => 'Име';

  @override
  String get architectRadialRotate => 'Завърти';

  @override
  String get architectRadialFlip => 'Обърни';

  @override
  String get architectRadialProperties => 'Инфо';

  @override
  String get architectRadialPoint => 'Точка';

  @override
  String get architectRadialSplit => 'Раздели';

  @override
  String get architectRadialCut => 'Срежи';

  @override
  String get architectRadialOffset => 'Офсет';

  @override
  String get architectMirrorMove => 'Огледало';

  @override
  String get architectMirrorMoveTooltip =>
      'Огледало с избор за запазване на оригинала';

  @override
  String get architectMirrorCopy => 'Огледало+';

  @override
  String get architectMirrorCopyTooltip => 'Огледално копиране';

  @override
  String get architectMirrorPromptPickAnchor => 'Избери опорна точка';

  @override
  String get architectMirrorPromptPickAxis => 'Избери втора точка на оста';

  @override
  String get architectMirrorAxisVertical => 'Вертикална';

  @override
  String get architectMirrorAxisHorizontal => 'Хоризонтална';

  @override
  String get architectEdgeDistance => 'Разстояние';

  @override
  String get architectRoofEdgeSizeInvalid =>
      'Този размер нарушава контура на ската.';

  @override
  String get architectPolygonExactOffset => 'Точно отместване';

  @override
  String get architectPolygonExactOffsetHint =>
      'Точно отместване: изтеглете ръб или връх, за да зададете посоката, после въведете разстоянието с клавиатурата на приложението.';

  @override
  String get architectEdgeOffsetHint =>
      'Положителната стойност мести навън, а отрицателната навътре. Разстоянието се измерва от първоначалния ръб.';

  @override
  String get architectVertexOffsetHint =>
      'Разстояние от първоначалния връх по посоката на изтегляне. С ± обръщате посоката.';

  @override
  String get architectEdgeSelectHint => 'Избери ръб';

  @override
  String get architectEdgeDistanceHint =>
      'Задай разстоянието чрез преместване на избрания ръб.';

  @override
  String get architectEdgeMoveHint =>
      'Мести ръба успоредно, заедно с двата му края.';

  @override
  String get architectEdgeMove => 'Мести ръб';

  @override
  String get architectEdgePullHint =>
      'Изтегли ръба със запазване на старите върхове.';

  @override
  String get architectEdgePull => 'Изтегли ръб';

  @override
  String get dragDuplicateAction => 'Drag+';

  @override
  String get dragDuplicateHint => 'Плъзни, за да поставиш копието';

  @override
  String get structuralBeamNamePrefix => 'Г';

  @override
  String get bimUnderlayReviewCompleteAction => 'Проверено';

  @override
  String get bimUnderlayReviewCompleteTooltip =>
      'Отбележи запазените елементи и отвори като проверени';

  @override
  String get bimNewPoint => 'Нова точка';

  @override
  String get bimNewPointHint => 'Плъзнете дръжката, после потвърдете.';

  @override
  String get architectNewPointPrompt => 'Позиция';

  @override
  String get architectNewPointInvalid => 'Извън краища и отвори';

  @override
  String get bimWallNewPointHelp =>
      'Добавя свързани сегменти. Срежи прекъсва връзката.';

  @override
  String get architectCanvasLight => 'Светъл фон';

  @override
  String get architectCanvasDark => 'Тъмен фон';

  @override
  String get architectWallType => 'Тип стена';

  @override
  String get architectWallFollowStorey => 'По етаж';

  @override
  String get architectWallLeadingLine => 'Водеща линия';

  @override
  String get architectWallLeadingLineHelp =>
      'Изберете ос или лице за водене на текущия и следващите сегменти.';

  @override
  String get architectWallCoreThickness => 'Дебелина ядро';

  @override
  String get architectPropertyTotal => 'Общо';

  @override
  String get architectMaterialBrick => 'Тухла';

  @override
  String get architectMaterialConcrete => 'Бетон';

  @override
  String get architectMaterialTimber => 'Дърво';

  @override
  String get architectMaterialPanel => 'Термопанел';

  @override
  String get architectInsulationXps => 'XPS';

  @override
  String get architectInsulationEps => 'EPS';

  @override
  String get architectInsulationStoneWool => 'Каменна вата';

  @override
  String get architectSettings => 'Настройки';

  @override
  String get architectGhostStoreys => 'Съседни етажи';

  @override
  String get architectGhostStoreyAboveOnly => 'Само горният етаж';

  @override
  String get architectUpperOverhangs => 'Еркери и балкони от горен етаж';

  @override
  String get architectUpperOverhangsHelp =>
      'Автоматично показване на еркери и балкони от горния етаж с пунктирана линия';

  @override
  String get architectOverhangErker => 'Еркер';

  @override
  String get architectOverhangBalcony => 'Балкон';

  @override
  String get architectDrawingGrid => 'Мрежа';

  @override
  String get architectSnap => 'Прилепване';

  @override
  String get architectHandleOffsetLength => 'Дължина на изнесената линия';

  @override
  String get architectAxesWallThickness => 'Ядро за оси';

  @override
  String get architectAxesFromWallsHelp =>
      'Постави оси през ядрата на стените на този етаж. Задай дебелината на ядрото в Настройки.';

  @override
  String get architectAxesNoMatchingWalls =>
      'Няма стени с избраната дебелина на ядрото.';

  @override
  String architectAxesGenerated(int count) {
    return 'Добавени оси: $count';
  }

  @override
  String get architectDimensionChain => 'Верига';

  @override
  String get architectDimensionScale => 'Мащаб на размерите';

  @override
  String get architectDimensionSingle => 'Единичен';

  @override
  String get architectDimensionExterior => 'Външен';

  @override
  String get architectDimensionExteriorHelp =>
      'Редове: отвори, стенни участъци, общ размер на ядрото с отделна крайна изолация, оси. Разстоянието между редовете следва мащаба и големината на текста. Фасадните отвори и перпендикулярните оси се включват автоматично; изборът по изолацията се отнася към ядрото.';

  @override
  String get architectDimensionInterior => 'Вътрешен';

  @override
  String get architectDimensionInteriorHint =>
      'Избери крайни стени и прегради, после постави линията.';

  @override
  String get architectDimensionInteriorHelp =>
      'Една линия измерва между вътрешните лица на крайните успоредни стени, с двете лица на междинните прегради.';

  @override
  String get architectDimensionAddWalls => 'Добави стени';

  @override
  String get architectDimensionEditPoints => 'Редактирай точки';

  @override
  String get architectDimensionEditPointsHint =>
      'Тапни стена за добавяне или минус за премахване. Зеленото тикче запазва.';

  @override
  String get architectDimensionRemoveReference => 'Премахни от размера';

  @override
  String get architectDimensionKeepReferences =>
      'Добави друга опорна точка, преди да премахнеш тази; размерът изисква два различни края.';

  @override
  String get architectDimensionConfirm => 'Запази показания размер';

  @override
  String get architectDimensionAddWallsHint =>
      'Избери пропуснатите успоредни стени и потвърди. Размерната линия остава на място.';

  @override
  String get architectDimensionStartHint => 'Избери първата измервана точка.';

  @override
  String get architectDimensionEndHint =>
      'Избери втората измервана точка, после постави размерната линия.';

  @override
  String get architectDimensionContinue => 'Продължи';

  @override
  String get architectDimensionFinish => 'Завърши';

  @override
  String get architectDimensionPlace => 'Постави';

  @override
  String get architectDimensionChainHint =>
      'Избери стени или точки. Зеленото тикче запазва, минусът премахва.';

  @override
  String get architectDimensionDirectionHint =>
      'Избери стена или линия, успоредна на размерната линия.';

  @override
  String get architectDimensionPositionHint =>
      'Посочи място за размерната линия или въведи точно отстояние.';

  @override
  String get architectSelectionCycleHelp =>
      'Тап за избор; повторен тап обхожда застъпванията. Задръж за меню.';

  @override
  String get architectDimensionOverall => 'Общ размер';

  @override
  String get architectDimensionSnap30cm => '30 см';

  @override
  String get architectDimensionSnap40cm => '40 см';

  @override
  String get architectDimensionNewPoint => 'Нова точка';

  @override
  String get architectStoreyGround => 'Партер';

  @override
  String get architectStoreyFloor => 'Етаж';

  @override
  String architectSelectionDoorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count врати',
      one: '1 врата',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionWindowsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count прозореца',
      one: '1 прозорец',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionZonesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count зони',
      one: '1 зона',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionAxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count оси',
      one: '1 ос',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionCadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count CAD',
      one: '1 CAD',
    );
    return '$_temp0';
  }

  @override
  String get snapCorner => 'Ъгъл';

  @override
  String get snapEdge => 'Ръб';

  @override
  String get snapMerge => 'Обединяване';

  @override
  String get snapDoorJamb => 'Каса на врата';

  @override
  String get snapWindowJamb => 'Каса на прозорец';

  @override
  String get architectDoorSillNone => 'Без праг';

  @override
  String get architectDoorSillStep => 'Праг: 15 cm';

  @override
  String get architectZoneCatLiving => 'Дневна';

  @override
  String get architectZoneCatBedroom => 'Спалня';

  @override
  String get architectZoneCatKitchen => 'Кухня';

  @override
  String get architectZoneCatCorridor => 'Коридор';

  @override
  String get architectZoneCatBathroom => 'Баня / WC';

  @override
  String get architectZoneCatTerrace => 'Тераса';

  @override
  String get architectZoneCatStorage => 'Склад / Мокро';

  @override
  String get architectZoneCatOffice => 'Кабинет / Офис';

  @override
  String get architectZoneCatCustom => 'Помещение';

  @override
  String get architectFenestrationPresetSingleCasement => 'Еднокрил прозорец';

  @override
  String get architectFenestrationPresetDoubleCasement => 'Двукрил прозорец';

  @override
  String get architectFenestrationPresetDoubleWithCasing => 'Двукрил с перваз';

  @override
  String get architectFenestrationPresetTripleCasement => 'Трикрил прозорец';

  @override
  String get architectFenestrationPresetWithTransom => 'Прозорец с фрамуга';

  @override
  String get architectFenestrationPresetDoorInterior => 'Интериорна врата';

  @override
  String get architectFenestrationPresetDoorEntranceCasing =>
      'Входна врата с перваз';

  @override
  String get architectFenestrationPresetDoorBalconyGlass => 'Балконска врата';

  @override
  String get architectFenestrationPresetBalconyDoorRight =>
      'Балконска врата с прозорец вдясно';

  @override
  String get architectFenestrationPresetBalconyDoorLeft =>
      'Балконска врата с прозорец вляво';

  @override
  String get architectFenestrationPresetPortalDoorCenter =>
      'Врата с две витрини (портал)';

  @override
  String get architectCasingToggle => 'Перваз около отвора (Casing)';

  @override
  String get architectDoorCasing => 'Перваз';

  @override
  String get architectBrowseLibrary => 'Избери от библиотека...';

  @override
  String architectWallParapetPipe(int thickness, String height) {
    return 'Борд $thickness cm (тръба h=${height}m)';
  }

  @override
  String architectWallParapetCap(int thickness, String height) {
    return 'Борд $thickness cm (шапка h=${height}m)';
  }

  @override
  String get stairShape => 'Форма';

  @override
  String get stairStraight => 'Право';

  @override
  String get stairQuarterTurn => 'Г-образно';

  @override
  String get stairHalfTurn => 'П-образно';

  @override
  String get stairSpiral => 'Вито';

  @override
  String get stairSpiralOverlap => 'Вито с припокриване';

  @override
  String get stairWinders => 'Забежни стъпала';

  @override
  String get stairWindersHelp =>
      'Заменя площадката със стъпала в завоя. Броят и светлият вътрешен радиус се подбират автоматично, с минимум 23 cm по линията на 30 cm от тесния край като проектна цел. Нормативната приложимост зависи от предназначението и евакуацията. Завоят не заменя задължителната площадка по височина.';

  @override
  String get stairWinderCorner => 'В ъгъла';

  @override
  String get stairWinderCornerTread => 'Стъпало';

  @override
  String get stairWinderCornerRiser => 'Чело';

  @override
  String get stairWinderCornerHelp =>
      'Стъпало: едно стъпало преминава през външния ъгъл. Чело: границата между две стъпала е по ъглополовящата. И двата варианта имат светъл вътрешен радиус; опирането и армировката се проектират отделно.';

  @override
  String get stairWinderCount => 'Стъпала на 90°';

  @override
  String get stairWinderCountAuto => 'Автоматичен брой в завоя';

  @override
  String get stairWinderRadiusAuto => 'Автоматичен радиус в завоя';

  @override
  String get stairOverlapHelp =>
      'Повече от един оборот. Светлата височина се проверява между застъпващите се части с отчитане на бетона и настилката.';

  @override
  String get stairTurnLeft => 'Завой наляво';

  @override
  String get stairTurnRight => 'Завой надясно';

  @override
  String get stairPlaceHelp =>
      'Посочи външния ъгъл на първото стъпало, после посоката на изкачване. Дължината и стъпалата се изчисляват от котите.';

  @override
  String get stairCode => 'Нормативна база';

  @override
  String get stairCodeBulgaria => 'България · BG-2025.1';

  @override
  String get stairCodeGeometry => 'Само геометрия';

  @override
  String get stairUse => 'Предназначение';

  @override
  String get stairUsePrivate => 'В жилище';

  @override
  String get stairUseCommon => 'Нова многофамилна';

  @override
  String get stairUsePublic => 'Обществена сграда';

  @override
  String get stairUseAssembly => 'Обществено, над 200 души';

  @override
  String get stairUseOutdoor => 'Нов градски маршрут';

  @override
  String get stairEvacuation => 'Евакуация';

  @override
  String get stairUnspecified => 'Неуточнено';

  @override
  String get stairNoEvacuation => 'Извън евакуационен път';

  @override
  String get stairUpTo15 => 'До 15 души';

  @override
  String get stair16To50 => '16–50 души';

  @override
  String get stairOver50 => 'Над 50 души';

  @override
  String get stairRise => 'Изкачване';

  @override
  String get stairFollowStoreys => 'От етажите';

  @override
  String get stairHeightMode => 'Височина';

  @override
  String get stairHeightManual => 'Ръчно';

  @override
  String get stairHeightModeHelp =>
      'От етажите: изкачването се изчислява до горния етаж от зададеното начало. Ръчно: въвеждате общото изкачване и то се запазва при промяна на етажите.';

  @override
  String get stairStartOffset => 'Начало от кота';

  @override
  String get stairStartOffsetHelp =>
      'Височина на началото спрямо етажната кота. 0 е на етажа, положителна стойност е над него, отрицателна — под него. Изкачването се измерва от това начало.';

  @override
  String get stairUpperStorey => 'Горен етаж';

  @override
  String get stairFloorHeight => 'Височина на етажа';

  @override
  String get stairClearWidth => 'Светла широчина';

  @override
  String get stairRisers => 'Подстъпи';

  @override
  String get stairRiser => 'Височина на стъпало';

  @override
  String get stairGoing => 'Широчина на стъпало';

  @override
  String get stairLanding => 'Дълбочина на площадка';

  @override
  String get stairInnerRadius => 'Светъл вътрешен радиус';

  @override
  String get stairSweep => 'Ъгъл на завъртане';

  @override
  String get stairAutomatic => 'Авто';

  @override
  String get stairFit => 'Преизчисли';

  @override
  String get stairFitHelp =>
      'Подбира подстъпи, стъпка, широчина и вътрешен радиус за избрания профил. Запазва височината и посоката.';

  @override
  String get stairAdvanced => 'Размери';

  @override
  String get stairChecks => 'Проверки';

  @override
  String get stairCheckPass => 'Изпълнено';

  @override
  String get stairCheckError => 'Нарушение';

  @override
  String get stairCheckAdvice => 'Препоръка за удобство';

  @override
  String get stairCheckReview => 'Непроверено';

  @override
  String get stairDraft => 'Запази като чернова';

  @override
  String get stairDraftHelp =>
      'Черновите могат да съдържат нарушения и се чертаят в червено.';

  @override
  String get stairIncomplete =>
      'Проверява се геометрията. Просветът, парапетите, настилките и целият евакуационен път изискват проектна проверка.';

  @override
  String get stairCheckSlope => 'Наклон на рамото';

  @override
  String get stairCheckFlightRise => 'Височина на рамо';

  @override
  String get stairCheckInner30 => 'Стъпало на 30 см';

  @override
  String get stairCheckInner => 'Стъпало при тесния край';

  @override
  String get stairCheckDiameter => 'Светъл вътрешен диаметър';

  @override
  String get stairCheckComfort => 'Удобство · 2h + b';

  @override
  String get stairCheckCapacity => 'Капацитет и пожарен клас';

  @override
  String get stairCheckHeadroom => 'Просвет и отвор в плочата';

  @override
  String get stairCheckHandrails => 'Парапети и ръкохватки';

  @override
  String get stairCheckFinishes => 'Чела, тактилни ивици и настилки';

  @override
  String get stairCheckAccessibility => 'Достъпност на вити стъпала';

  @override
  String get stairCheckScope => 'Други приложими изисквания';

  @override
  String get stairCheckVersion => 'Непозната версия на нормите';

  @override
  String get stairCheckUpperStorey =>
      'Проверете горната кота: липсва етаж или изкачването е извън 0–30 м';

  @override
  String get stairRulesSources => 'Нормативни източници';

  @override
  String get stairFireSource => 'Пожарна безопасност · Iз-1971, редакция 2025';

  @override
  String get stairAccessSource => 'Достъпност · РД-02-20-2/2021, чл. 18 и 55';

  @override
  String get stairClearDimensionsHelp =>
      'Размерите са светли, между ограничаващите проекции на ръкохватките. Вътрешният радиус започва от ограничаващия вътрешен ръб или проекцията на парапета.';

  @override
  String get stairUnsupported =>
      'Невалидни размери на стълбата. Проверете въведените стойности.';

  @override
  String get stairLegacy =>
      'Схематично стълбище. Преизчисли, за да го превърнеш в параметрично.';

  @override
  String get stairCheckGroupSteps => 'Подстъпи в група';

  @override
  String architectWallOvershootDetected(int distance) {
    return 'Изскачащ край: $distance cm';
  }

  @override
  String get architectWallOvershootTrim => 'Изчисти';

  @override
  String get architectWallOvershootDismiss => 'Отказ';

  @override
  String architectWallOvershootTrimmed(int distance) {
    return 'Изскачащият край е изчистен ($distance cm)';
  }

  @override
  String get architectWallOvershootTooltip =>
      'Изчистване на изскачащия край до ъгъла';

  @override
  String get architectRadialJoin => 'Свържи';

  @override
  String get architectWallJoinTooltip => 'Съединяване на стени (Join)';

  @override
  String get architectWallJoinSelectSecond =>
      'Изберете втора стена за съединяване';

  @override
  String get architectWallJoinSuccess => 'Стените са съединени';

  @override
  String get architectWallJoinIncompatible => 'Стените не могат да се съединят';

  @override
  String get architectWallStraighten => 'Изправи';

  @override
  String get architectWallStraightened => 'Стената е изправена';

  @override
  String get architectWallAlreadyStraight => 'Стената вече е права';

  @override
  String get stairRailing => 'Парапет';

  @override
  String get stairSmartRailingHelp =>
      'Парапет при отворени страни, ръкохватка до висока стена. При врати, прозорци и ниски стени се запазва парапетът.';

  @override
  String get stairLabel => 'Надпис';

  @override
  String stairPlanStepsLabel(int count, String going, String riser) {
    return '$count ст. $going/$riser см';
  }

  @override
  String stairPlanRiseLabel(String height) {
    return 'H=$height м';
  }

  @override
  String get stairDetails => 'Детайл';

  @override
  String get stairGuardHeight => 'Височина на парапета';

  @override
  String get stairHandrailHeight => 'Височина на ръкохватката';

  @override
  String get stairConcreteThickness => 'Бетонна плоча';

  @override
  String get stairFinishThickness => 'Настилка';

  @override
  String get stairNosing => 'Издаване на ръба';

  @override
  String get stairDetailsHelp =>
      'Дебелината на плочата е вертикална. Размерите са за изчертаване; проверете конструктивната дебелина, светлата широчина между ръкохватките и приложимите изисквания.';

  @override
  String get stairSection => 'Разрез';

  @override
  String get stairSectionHint =>
      'Посочи две точки в плана, за да преместиш и завъртиш разреза.';

  @override
  String get stairSectionReset => 'Начален разрез';

  @override
  String get stairSectionEmpty =>
      'Разрезът не пресича стълбата. Посочи две нови точки в плана.';

  @override
  String get stairSectionPlan => 'Разрез в плана';

  @override
  String get stairSectionCutHeight => 'Хоризонтален срез';

  @override
  String get slabLayers => 'Слоеве';

  @override
  String get slabAssembly => 'Състав';

  @override
  String get slabAbove => 'Над бетона';

  @override
  String get slabBelow => 'Под бетона';

  @override
  String get slabCore => 'Бетон';

  @override
  String get slabOffsetTab => 'Отместване';

  @override
  String get slabFinishedFloorOffset => 'Отместване на готовия под';

  @override
  String get slabFinishedLevel => 'Готов под';

  @override
  String get slabBottomLevel => 'Долна кота';

  @override
  String get slabPreset => 'Зареди състав';

  @override
  String get slabAllUsages => 'Всички';

  @override
  String get slabOnlyThis => 'Само тази';

  @override
  String get slabShared => 'Промени общия тип';

  @override
  String get slabSharedHelp =>
      'Записът обновява всички плочи с този тип. Избери „Само тази“ за отделен вариант.';

  @override
  String get slabNewType => 'Нов състав';

  @override
  String get slabLibrary => 'Лична библиотека';

  @override
  String get slabLibrarySaved => 'Съставът е запазен в библиотеката.';

  @override
  String get slabSaveLibrary => 'Запази в библиотеката';

  @override
  String get slabDeleteLibrary => 'Изтрий от библиотеката';

  @override
  String get slabLibraryDeleted => 'Съставът е изтрит от библиотеката.';

  @override
  String slabDeleteConfirm(String name) {
    return 'Изтриване на „$name“ от личната библиотека?';
  }

  @override
  String get slabLibraryFailed => 'Библиотеката не е записана.';

  @override
  String get slabPresetHelp =>
      'Редактируеми начални дебелини, без изчисление за сградата. Фундамент: хидроизолация под бетона; под върху терен: над бетона. Студен таван: непроходима изолация. Изолиран таван: окачена облицовка. Покривите и терасите имат едно поле за наклон; връзките и отводняването се детайлират отделно.';

  @override
  String get slabAddLayer => 'Добави слой';

  @override
  String get slabEditLayer => 'Слой';

  @override
  String get slabMaterial => 'Материал';

  @override
  String get slabRole => 'Функция';

  @override
  String get slabThicknessMm => 'Дебелина (mm)';

  @override
  String get slabSlope => 'Наклон (%)';

  @override
  String get slabDirection => 'Посока на оттичане';

  @override
  String get slabDirectionHelp =>
      'Посочи две точки в плана — от високото към ниското.';

  @override
  String get slabDirectionRequired => 'Задай посока на оттичане в прегледа.';

  @override
  String get slabInvalid =>
      'Провери дебелините, имената и наклона. Само един горен слой може да е с наклон.';

  @override
  String get slabDuplicate => 'Дублирай слой';

  @override
  String get slabMoveUp => 'Нагоре';

  @override
  String get slabMoveDown => 'Надолу';

  @override
  String get slabFinish => 'Покритие';

  @override
  String get slabFinishTile => 'Плочки';

  @override
  String get slabFinishParquet => 'Паркет';

  @override
  String get slabFinishWet => 'Мокро';

  @override
  String get slabNaturalGround => 'Естествен терен';

  @override
  String get buildingSections => 'Разрези';

  @override
  String get buildingSection => 'Разрез';

  @override
  String get buildingSectionNew => 'Нов разрез';

  @override
  String get buildingSectionCut => 'Промени сечението';

  @override
  String get buildingSectionHint =>
      'Задай линията на разреза, после посоката на гледане.';

  @override
  String get buildingSectionEmpty => 'Няма пресечени елементи.';

  @override
  String get slabDetail => 'Детайл — настилки';

  @override
  String get slabDetailPick => 'Посочи плоча, после постави надписите.';

  @override
  String get slabDetailMove => 'Посочи място за надписите.';

  @override
  String get slabDetailLost => 'Загубена връзка';

  @override
  String get slabDetailReattach => 'Свържи отново';

  @override
  String get slabDetailHere => 'тук';

  @override
  String get slabDetailSide => 'Обърни надписите';

  @override
  String get slabDetailRemove => 'Премахни детайла';

  @override
  String get slabSectionDelete => 'Изтрий разреза';

  @override
  String get slabMatConcrete => 'Стоманобетон';

  @override
  String get slabMatAeratedConcrete => 'Газобетон';

  @override
  String get slabMatTimber => 'Дърво / греди';

  @override
  String get slabPresetTimberJoist => 'Дървен междуетажен под (гредоред)';

  @override
  String get architectStructuralScheme => 'Конструктивна схема';

  @override
  String get architectStructuralSchemeFlatSlab =>
      'Безгредова плоча (Гладка плоча)';

  @override
  String get architectStructuralSchemeBeamAndSlab =>
      'Гредова система (Плоча с греди)';

  @override
  String get architectStructuralSchemeSandwichPanels => 'Стенни термопанели';

  @override
  String get architectStructuralSchemeRoundLogs =>
      'Дървена (Кръгли трупи / Гредоред)';

  @override
  String get architectStructuralSchemeStudFrame =>
      'Сухо строителство (Щендери / Рамка)';

  @override
  String get architectPerimeterBeamDepth => 'Височина на външна греда';

  @override
  String get architectPerimeterBeamDepthHelp =>
      'Обща височина на външните СТБ греди под конструктивната плоча';

  @override
  String get hatchPatternAeratedConcrete => 'Газобетон';

  @override
  String get slabMatTile => 'Плочки';

  @override
  String get slabMatTileAdhesive => 'Лепило за плочки';

  @override
  String get slabMatParquet => 'Паркет';

  @override
  String get slabMatUnderlay => 'Подложка за паркет';

  @override
  String get slabMatScreed => 'Циментова замазка';

  @override
  String get slabMatPeFoil => 'Разделително PE фолио';

  @override
  String get slabMatXps => 'XPS';

  @override
  String get slabMatFloorInsulation => 'Твърда подова топлоизолация';

  @override
  String get slabMatAcousticWool => 'Ударна шумоизолация';

  @override
  String get slabMatMineralWool => 'Минерална вата';

  @override
  String get slabMatRoofInsulation => 'Твърда покривна топлоизолация';

  @override
  String get slabMatWaterproofing => 'Хидроизолация';

  @override
  String get slabMatVapourBarrier => 'Пароизолация';

  @override
  String get slabMatBreathableMembrane => 'Паропропусклива защита';

  @override
  String get slabMatGeotextile => 'Геотекстил';

  @override
  String get slabMatGravel => 'Чакъл';

  @override
  String get slabMatBallast => 'Баластра';

  @override
  String get slabMatCompactedFill => 'Уплътнен насип';

  @override
  String get slabMatBlindingConcrete => 'Подложен бетон';

  @override
  String get slabMatPlaster => 'Таванска мазилка';

  @override
  String get slabMatProtectiveRender => 'Защитна армирана шпакловка';

  @override
  String get slabMatPlasterboard => 'Гипсокартонена облицовка';

  @override
  String get slabMatAdhesive => 'Лепило за изолация';

  @override
  String get slabMatCustom => 'Друг материал';

  @override
  String get slabUseFoundation => 'Фундаментна';

  @override
  String get slabUseGround => 'Върху терен';

  @override
  String get slabUseBasement => 'Над сутерен';

  @override
  String get slabUseIntermediate => 'Междуетажна';

  @override
  String get slabUseColdAttic => 'Под студен таван';

  @override
  String get slabUseInsulatedCeiling => 'Изолация отдолу';

  @override
  String get slabUseWarmRoof => 'Класически покрив';

  @override
  String get slabUseInvertedRoof => 'Обърнат покрив';

  @override
  String get slabUseTerrace => 'Тераса над отопляем обем';

  @override
  String get slabRoleFinish => 'Покритие';

  @override
  String get slabRoleAdhesive => 'Залепване';

  @override
  String get slabRoleScreed => 'Замазка';

  @override
  String get slabRoleSeparation => 'Разделяне';

  @override
  String get slabRoleInsulation => 'Топлоизолация';

  @override
  String get slabRoleAcoustic => 'Шумоизолация';

  @override
  String get slabRoleWaterproofing => 'Хидроизолация';

  @override
  String get slabRoleVapourControl => 'Пароконтрол';

  @override
  String get slabRoleSlope => 'Наклон';

  @override
  String get slabRoleCeiling => 'Таван';

  @override
  String get slabRoleBase => 'Основа';

  @override
  String get slabRoleFill => 'Насип';

  @override
  String get slabRoleProtection => 'Защита';

  @override
  String get architectFacades => 'Фасади';

  @override
  String get architectFacade => 'Фасада';

  @override
  String get architectFacadeNew => 'Нова фасада';

  @override
  String get architectFacadeEdit => 'Редактирай маркера';

  @override
  String get architectFacadeReverse => 'Обърни изгледа';

  @override
  String get architectFacadePlan => 'План';

  @override
  String get architectFacadeStartHint =>
      'Посочи първата точка на маркера извън сградата.';

  @override
  String get architectFacadeEndHint =>
      'Посочи втората точка, успоредно на фасадата.';

  @override
  String get architectFacadeSideHint =>
      'Посочи страната към сградата за посока на гледане.';

  @override
  String get architectFacadeEmpty =>
      'Няма елементи в изгледа. Провери обхвата и посоката на маркера.';

  @override
  String get architectNorth => 'Север';

  @override
  String get architectNorthPlace => 'Постави север';

  @override
  String get architectNorthHelp =>
      'Завърти знака, за да зададеш север. Имената на фасадите се обновяват автоматично.';

  @override
  String get architectNorthAngle => 'Ъгъл';

  @override
  String get architectNorthAngleHelp =>
      'Ъгъл по часовника от горната посока на плана (0°).';

  @override
  String get architectNorthInvalidAngle => 'Въведи валиден ъгъл.';

  @override
  String get architectNorthPositionHint => 'Посочи мястото на знака за север.';

  @override
  String get architectNorthDirectionHint => 'Посочи точка към север.';

  @override
  String get architectNorthSymbolLetter => 'С';

  @override
  String get architectNorthTemplate => 'Шаблон';

  @override
  String get architectNorthCompass => 'Компас';

  @override
  String get architectNorthArrow => 'Стрелка';

  @override
  String get architectNorthDiamond => 'Ромб';

  @override
  String get architectFacadeNorth => 'Север';

  @override
  String get architectFacadeNorthEast => 'Североизток';

  @override
  String get architectFacadeEast => 'Изток';

  @override
  String get architectFacadeSouthEast => 'Югоизток';

  @override
  String get architectFacadeSouth => 'Юг';

  @override
  String get architectFacadeSouthWest => 'Югозапад';

  @override
  String get architectFacadeWest => 'Запад';

  @override
  String get architectFacadeNorthWest => 'Северозапад';

  @override
  String get architectToolRoof => 'Покрив';

  @override
  String get architectRoofs => 'Покриви';

  @override
  String get architectRoofPlane => 'Покривен скат';

  @override
  String get architectRoofDrawRect => 'Правоъг.';

  @override
  String get architectRoofDrawPoly => 'Полигон';

  @override
  String get architectRoofAuto => 'Авто-покрив';

  @override
  String get architectRoofAutoGable => 'Двускатен';

  @override
  String get architectRoofAutoHip => 'Четирискатен';

  @override
  String get architectRoofAutoShed => 'Едноскатен';

  @override
  String get architectRoofAutoFlat => 'Плосък';

  @override
  String architectRoofAutoCreated(int count) {
    return 'Генерирани са $count покривни ската';
  }

  @override
  String get architectRoofAutoNoWalls =>
      'Първо начертай външни стени за автоматичен покрив.';

  @override
  String get architectRoofSlope => 'Наклон';

  @override
  String get architectRoofOverhang => 'Стреха';

  @override
  String get architectRoofManualSupport => 'Ръчно положение на опората';

  @override
  String get architectRoofSupportDistance => 'От стрехата';

  @override
  String get architectRoofManualSupportHelp =>
      'Хоризонтално разстояние от ръба на стрехата до оста на пояса и дървената греда. Махнете отметката, за да следват носещата стена автоматично.';

  @override
  String get architectRoofSupportDistanceInvalid =>
      'Въведете разстояние в рамките на ската.';

  @override
  String get architectRoofBaseElev => 'Кота стреха';

  @override
  String get architectRoofRidgeElev => 'Кота било';

  @override
  String get architectRoofSwitchEaves => 'Смени стреха';

  @override
  String get architectRoofSwitchEavesTooltip =>
      'Смени кой ръб е долната стреха (или докосни ръб в чертежа)';

  @override
  String get architectRoofLayers => 'Пластове и дърво';

  @override
  String get architectRoofLayersShort => 'Детайл';

  @override
  String get architectRoofPresetPitchedTiles =>
      'Класически дървен покрив с керемиди';

  @override
  String get architectRoofPresetWarmPitched => 'Топъл скатен покрив (обитаем)';

  @override
  String get architectRoofPresetStandingSeam =>
      'Скатен покрив с фалцова ламарина';

  @override
  String get architectRoofPresetFlatWarm =>
      'Плосък топъл стоманобетонен покрив';

  @override
  String get architectRoofPresetCustom => 'Потребителски покривен пакет';

  @override
  String get architectRoofRoleCovering => 'Покритие';

  @override
  String get architectRoofRoleBattens => 'Летви';

  @override
  String get architectRoofRoleCounterBattens => 'Контралетви';

  @override
  String get architectRoofRoleUnderlayment => 'Дишаща мембрана';

  @override
  String get architectRoofRoleBoarding => 'Дъсчена обшивка';

  @override
  String get architectRoofRoleRafters => 'Ребра';

  @override
  String get architectRoofRoleInsulation => 'Топлоизолация';

  @override
  String get architectRoofRoleVapourBarrier => 'Пароизолация';

  @override
  String get architectRoofRoleStructure => 'Носеща плоча';

  @override
  String get architectRoofRoleInterior => 'Вътрешна обшивка';

  @override
  String get architectRoofMatClayTiles => 'Керемиди';

  @override
  String get architectRoofMatConcreteTiles => 'Бетонни керемиди';

  @override
  String get architectRoofMatMetalSeam => 'Фалцова ламарина';

  @override
  String get architectRoofMatBitumenShingles => 'Битумни керемиди';

  @override
  String get architectRoofMatTimberBoarding => 'Дъсчена обшивка';

  @override
  String get architectRoofMatOsb => 'OSB плоскост';

  @override
  String get architectRoofMatBreathableMembrane => 'Паропропусклива мембрана';

  @override
  String get architectRoofMatVapourBarrier => 'Пароизолационно фолио';

  @override
  String get architectRoofMatMineralWool => 'Минерална вата';

  @override
  String get architectRoofMatXps => 'Екструдиран полистирен XPS';

  @override
  String get architectRoofMatWaterproofing => 'Хидроизолационна мембрана';

  @override
  String get architectRoofMatSlopeScreed => 'Замазка за наклон';

  @override
  String get architectRoofMatRcSlab => 'Стоманобетон';

  @override
  String get architectRoofMatPlasterboard => 'Гипсокартон';

  @override
  String get architectRoofTimberSection => 'Дървена конструкция и сечения';

  @override
  String get architectRoofBattensLabel => 'Летви';

  @override
  String get architectRoofCounterBattensLabel => 'Контралетви';

  @override
  String get architectRoofRaftersLabel => 'Ребра';

  @override
  String get architectRoofWallPlateLabel => 'Мауерлат';

  @override
  String get architectRoofRidgePurlinLabel => 'Билова столица';

  @override
  String get architectRoofFasciaLabel => 'Челна дъска при стрехата';

  @override
  String get architectRoofEavesCutLabel => 'Оформление на стрехата';

  @override
  String get architectRoofEavesCutPlumb => 'Вертикален срез';

  @override
  String get architectRoofEavesCutSquare => 'Перпендикулярен';

  @override
  String get architectRoofEavesCutBox => 'Хоризонтален сачак';

  @override
  String get architectRoofStepLabel => 'Стъпка';

  @override
  String get architectRoofHintStart =>
      'Задръж и плъзни за първи ъгъл на ската или избери Авто-покрив.';

  @override
  String architectRoofHintNext(int count) {
    return 'Избери следващ ъгъл ($count т.). Натисни Готово за затваряне.';
  }

  @override
  String get architectRoofSectionDetailTitle => 'Покривен детайл';

  @override
  String get architectSectionStartHint => 'Посочи началото на разреза.';

  @override
  String get architectViewEndHint => 'Посочи края по водачите за подравняване.';

  @override
  String get architectViewDirectionHint =>
      'Посочи посоката и кликни крайната граница на гледката.';

  @override
  String architectSectionNumber(int number) {
    return 'Разрез $number';
  }

  @override
  String architectSectionTitle(String marker) {
    return 'Разрез $marker-$marker';
  }

  @override
  String get architectManageViews => 'Управление';

  @override
  String get architectViewDrawingEmpty =>
      'Изберете или създайте изглед от менюто.';

  @override
  String get architectOpeningClearance => 'Чисто разстояние (простенок)';

  @override
  String architectOpeningModularSnap(int step) {
    return 'Модулна стъпка ($step cm)';
  }

  @override
  String get architectRoofSetEavesHere => 'Стреха тук';

  @override
  String get architectRoofSetEavesHereTooltip =>
      'Задай избраната отсечка като долна стреха (скатът се изкачва от нея)';

  @override
  String get architectRoofFlipSlope => 'Обърни 180°';

  @override
  String get architectRoofFlipSlopeTooltip =>
      'Обърни посоката на наклона на ската на 180°';

  @override
  String get architectRoofDirection => 'Посока';

  @override
  String get architectRoofDirectionTooltip =>
      'Посока на оттичане и избор на стреха';

  @override
  String get architectRoofRotateSlope => 'Следващ ръб';

  @override
  String get architectRoofRotateSlopeTooltip =>
      'Задай следващия ръб на ската за стреха';

  @override
  String get architectRoofAttachToWalls => 'Прикрепи към стените';

  @override
  String get architectRoofAttachToWallsSubtitle =>
      'Автоматично прикрепя покрива към най-високата точка на стените с конструктивен детайл';

  @override
  String get architectRoofAlignOnce => 'По стените';

  @override
  String get architectRoofAlignOnceHelp =>
      'Задава еднократно височината по носещите стени. Ръчните премествания запазват зададената височина.';

  @override
  String get architectRoofRingBeamLabel => '10 см стоманобетонен пояс';

  @override
  String get architectRoofMetalFlashingLabel => 'Метална обшивка (капелник)';

  @override
  String get architectRoofMoveVerticalAction => 'Премести нагоре / надолу';

  @override
  String get architectRoofSnapToWallsAction => 'Прикрепи към стени';

  @override
  String get architectRoofPropertiesAction => 'Свойства';

  @override
  String get architectRoofPlan => 'Покривни линии';

  @override
  String get architectAddRoofPlan => 'Добави Покривни линии';

  @override
  String get architectRoofPlanUnderlay => 'Пунктир на ограждащите стени';

  @override
  String get architectRoofPlanSubtitle =>
      'Генерален покривен план с пунктир на фасадните стени';

  @override
  String get architectSitePlan => 'Ситуация';

  @override
  String get architectSiteUnderlay => 'Подложка';

  @override
  String get architectSiteHideFromPlan => 'Скрий от ситуацията';

  @override
  String get architectSitePickVisibleCad => 'Посочи обекти за скриване';

  @override
  String get architectSitePickHiddenCad => 'Посочи обекти за връщане';

  @override
  String architectSiteCadSelectionCount(int count) {
    return 'Избрани $count';
  }

  @override
  String get architectSiteShowHiddenCad => 'Покажи скритите';

  @override
  String get architectSiteNextCadEntity => 'Следващ обект';

  @override
  String get architectSiteRestoreCad => 'Върни';

  @override
  String get architectSiteHideCad => 'Скрий';

  @override
  String get architectSiteRasterReady => 'Подложката е поставена';

  @override
  String get architectSiteAlign => 'Подравни';

  @override
  String get architectSiteAlignmentDone => 'Подравняването е приложено';

  @override
  String get architectSiteParcel => 'Имот';

  @override
  String get architectSiteSetback => 'Линия на застрояване';

  @override
  String get architectSiteSelectLine => 'Посочи линия от подложката';

  @override
  String get architectSiteTwoPoints => 'Две точки';

  @override
  String get architectSiteNextLine => 'Следваща линия';

  @override
  String get architectSiteFloorPreview => 'На етажа';

  @override
  String get architectSiteFlip => 'Обърни';

  @override
  String get architectSiteHorizontal => 'Хоризонтално';

  @override
  String get architectSiteVertical => 'Вертикално';

  @override
  String get architectSiteParcelTrace => 'Посочи върховете на имота';

  @override
  String get architectSiteParcelPointMode => 'Точки';

  @override
  String get architectSiteParcelSideMode => 'Контур';

  @override
  String get architectSiteParcelEdit => 'Посочи връх за преместване';

  @override
  String get architectSiteParcelMoveVertex => 'Посочи новото място на върха';

  @override
  String get architectSiteParcelClose => 'Затвори';

  @override
  String get architectSiteParcelInvalid => 'Контурът или отстъпът е невалиден';

  @override
  String get architectSitePickBoundary => 'Посочи имотна страна';

  @override
  String get architectSiteParcelConnectSide => 'Посочи съседна страна';

  @override
  String get architectSiteParcelConfirmSide => 'Потвърди отсечката';

  @override
  String get architectSiteParcelRejectSide => 'Отхвърли избора';

  @override
  String get architectSiteParcelSideDoesNotFit =>
      'Страната не пасва на контура';

  @override
  String get architectSiteInvalidSetback => 'Линията не се побира в имота';

  @override
  String get architectSiteBuildingOutside => 'Контурът излиза от имота';

  @override
  String architectSiteParcelArea(String area) {
    return 'Площ $area m²';
  }

  @override
  String get architectSiteParcelCalibrationHint =>
      'При сканирана подложка първо провери мащаба';

  @override
  String get architectSitePlanSubtitle =>
      'Терен, хоризонтали, озеленяване и контур на сградата';

  @override
  String get architectStoreySiteAuto =>
      'Служебен чертеж за терен, хоризонтали и ситуация.';

  @override
  String architectRoofLowerLevelBadge(String level) {
    return 'Кота $level';
  }

  @override
  String get architectRoofDrawMultiPitch => 'Многоскатен';

  @override
  String get architectRoofDrawMansard => 'Мансарден';

  @override
  String get architectRoofIsMansard => 'Мансарден';

  @override
  String get architectRoofMakeMansard => 'Пречупи скат';

  @override
  String get architectRoofUpperSlope => 'Горен наклон';

  @override
  String get architectRoofBreakDistance => 'Пречупване';

  @override
  String get architectRoofMansardKnuckleTooltip =>
      'Провлачете за преместване на линията на пречупване';

  @override
  String get architectRoofKnucklePurlin => 'Междинна столица';

  @override
  String get architectRoofSnap45Degrees => '45° Скат / Било';

  @override
  String get architectRoofLinkedSlopes => 'Свързани скатове';

  @override
  String get architectRoofLinkedSlopesTooltip =>
      'Всички скатове в тази покривна група споделят общ наклон и височина на стрехата';

  @override
  String get architectRoofIndependentSlope => 'Индивидуален наклон';

  @override
  String get architectRoofIndependentSlopeTooltip =>
      'Този скат има индивидуален наклон (отключен от групата)';

  @override
  String get architectRoofToggleSlopeLockTooltip =>
      'Превключване между свързан наклон и индивидуален наклон';

  @override
  String get architectRoofMatchRidge => 'Изравни по било';

  @override
  String get architectRoofMatchRidgeTooltip =>
      'Напасва наклона, за да съвпадне с височината на главното било';

  @override
  String architectRoofRidgeHeightMatched(String degrees, String height) {
    return 'Наклонът е напаснат на $degrees° за кота било ${height}m';
  }

  @override
  String architectRoofSnapHipAngle(String angle) {
    return '$angle° Скат / Мавия';
  }

  @override
  String get architectRoofSnapHipIntersection => 'Пресечна точка на маии (45°)';

  @override
  String get architectRoofSnapCornerHipIntersection =>
      'Пресечна точка с 45° от ръб';

  @override
  String get architectRoofSnapPerpToCorner => 'Перпендикуляр към вътрешен ръб';

  @override
  String get architectRoofSnapRidgeAlignment => 'Подравняване по било / ръб';

  @override
  String get cad3dOrbit => 'Завъртане';

  @override
  String get cad3dPan => 'Преместване';

  @override
  String get cad3dWalk => 'Разходка';

  @override
  String get cad3dFirstPoint => 'Първа точка';

  @override
  String get cad3dSecondPoint => 'Втора точка';

  @override
  String get cad3dNativeDepthOn => 'Ускорено 3D';

  @override
  String get cad3dNativeDepthOff => 'Съвместим режим';

  @override
  String get cad3dShadingSmooth => 'Осветен';

  @override
  String get cad3dShadingFlat => 'Плосък';

  @override
  String get cad3dShadingXray => 'Прозрачен';

  @override
  String get cad3dCamera => 'Изглед';

  @override
  String get cad3dInvertY => 'Обърни вертикалното оглеждане';

  @override
  String get cad3dViewIsometric => 'Изометрия';

  @override
  String get cad3dViewTop => 'Отгоре';

  @override
  String get cad3dViewFront => 'Отпред';

  @override
  String get cad3dViewRight => 'Отдясно';

  @override
  String get cad3dViewBottom => 'Отдолу';

  @override
  String get cad3dViewBack => 'Отзад';

  @override
  String get cad3dThemeBlueprint => 'Чертеж';

  @override
  String get cad3dThemeStudio => 'Студио';

  @override
  String get cad3dThemeBlack => 'Черен';

  @override
  String get cad3dThemeWhite => 'Бял';

  @override
  String get architectProjectionInvalid =>
      'Елементът не се побира. Провери отвора, стената и разстоянията.';

  @override
  String get architectProjectionLeft => 'Вляво';

  @override
  String get architectProjectionRight => 'Вдясно';

  @override
  String get architectProjectionHead => 'До плоча';

  @override
  String get architectProjectionHorizontal => 'Мести странично';

  @override
  String get architectProjectionAlignSill => 'Подравни долу';

  @override
  String get architectProjectionAlignHead => 'Подравни горе';

  @override
  String get architectProjectionAlignLeft => 'Подравни вляво';

  @override
  String get architectProjectionAlignRight => 'Подравни вдясно';

  @override
  String get architectDistancePrecision => 'Знаци след запетаята';

  @override
  String get architectWizardExample => 'Пример:';

  @override
  String get architectWizardStoreysShort => 'Етажи';

  @override
  String get architectWizardElevation => 'Кота';

  @override
  String get architectWizardHeight => 'H=';

  @override
  String get architectWizardStoreyHeightHelp =>
      'Височина до следващия етаж, от готов под до готов под. При промяна на височината на сутерен се местят той и нивата под него. При промяна на или над проектната нула се местят горните нива. Настилките и таваните определят отделно светлата височина.';

  @override
  String get architectWizardAddBasement => 'Добави сутерен';

  @override
  String get architectWizardRemoveBasement => 'Премахни най-долния сутерен';

  @override
  String get architectWizardElevationHelp =>
      'Кота готов под спрямо проектната нула. Промяната запазва другите коти и преизчислява съседните височини.';

  @override
  String get architectWizardInvalidLevel => 'Проверете котите и височините.';

  @override
  String get architectWizardCreateShort => 'Създай';

  @override
  String get architectWizardHeightReference => 'готов под → готов под';

  @override
  String architectWallConcreteCode(String thickness) {
    return 'СБ $thickness';
  }

  @override
  String architectWallParapetCode(String thickness) {
    return 'Борд $thickness';
  }

  @override
  String architectWallTypeThicknessHint(String name, String thickness) {
    return '$name · $thickness cm';
  }

  @override
  String get architectWallQuickCore => 'Ядро';

  @override
  String get architectWallQuickInsulation => 'Изолация';

  @override
  String get architectWallInvalidThickness => 'Въведете валидна дебелина.';

  @override
  String get architectWallQuickThickness => 'Дебелина';

  @override
  String get wallTypesTitle => 'Типове стени';

  @override
  String get wallNewType => 'Нов тип';

  @override
  String get wallCompositionName => 'Име';

  @override
  String get wallLocation => 'Предназначение';

  @override
  String get wallExterior => 'Външна';

  @override
  String get wallInterior => 'Вътрешна';

  @override
  String get wallLayerCore => 'Ядро';

  @override
  String get wallLayerInsulation => 'Изолация';

  @override
  String get wallLayerFinish => 'Покритие';

  @override
  String get wallLayerRole => 'Роля на слоя';

  @override
  String get wallLayerAdd => 'Добави слой';

  @override
  String get wallLayerUp => 'Нагоре';

  @override
  String get wallLayerDown => 'Надолу';

  @override
  String get wallLayerOutsideInside => 'Вън → вътре';

  @override
  String get wallLayerSides => 'A → B';

  @override
  String get wallLayerInvalid =>
      'Задайте положителни дебелини и непрекъснато ядро.';

  @override
  String get wallSelectedScope => 'Само избраните стени';

  @override
  String wallTypeApply(int count) {
    return 'Приложи към типа ($count)';
  }

  @override
  String get wallTypeReplacement => 'Замени с';

  @override
  String wallTypeDeleteConfirm(String name) {
    return 'Изтриване на къстъм стена „$name“?';
  }

  @override
  String get wallTypeDeleted => 'Типът стена е изтрит.';

  @override
  String get wallTypeInUse => 'Изберете заместител за стените с този тип.';

  @override
  String get wallCompositionAction => 'Конструкция';

  @override
  String get wallManageTypes => 'Редактирай типовете';

  @override
  String get wallMaterialPlaster => 'Мазилка';

  @override
  String get wallMaterialRender => 'Фасадна мазилка';

  @override
  String get wallMaterialBoard => 'Гипсокартон';

  @override
  String get wallMaterialStone => 'Камък';

  @override
  String get wallPlinth => 'Цокъл';

  @override
  String get wallPlinthFinish => 'Завършек';

  @override
  String get wallPlinthBase => 'Базова кота (m)';

  @override
  String get wallPlinthBaseHelp =>
      'Проектна кота на долния ръб; H се измерва нагоре.';

  @override
  String get wallAdvanced => 'Още';

  @override
  String get wallTypeCopy => 'Копирай типа';

  @override
  String get wallMixedValue => 'Различни';

  @override
  String get wallArc => 'Заоблена стена';

  @override
  String get architectChordDistance => 'Разстояние до хордата';

  @override
  String get wallArcSagitta => 'Стрела';

  @override
  String get wallArcSagittaHelp =>
      'Разстояние от средата на хордата до средата на дъгата по водещата линия. Въведи 0 за изправяне.';

  @override
  String get wallArcDimensionHelp =>
      'Докоснете за промяна на стрелата или радиуса. Началото и краят остават неподвижни.';

  @override
  String get wallArcInvalidDimension =>
      'Невалиден размер за тази стена или отворите ѝ.';

  @override
  String get wallArcPickEnd => 'Посочи края на дъгата';

  @override
  String get wallArcConfirmChord =>
      'Потвърди дължината, после задай h и посока';

  @override
  String get wallArcPickThrough => 'Задай h и посока на дъгата';

  @override
  String get wallArcInvalidRadius => 'Радиусът е твърде малък за тази стена.';

  @override
  String get wallArcPickStart => 'Посочи началото на дъгата';

  @override
  String get wallArcFlipDirection => 'Обърни дъгата';

  @override
  String get wallArcFlipDirectionTooltip =>
      'Обърни посоката на извивката на противоположната страна';

  @override
  String get wallPlinthEnabled => 'Включен';

  @override
  String get wallArcMode => 'Дъга';

  @override
  String get architectZonePresets => 'Имена и покрития';

  @override
  String get architectZoneManualHelp =>
      'Ръчна: редактиране по точки и отсечки. Махнете отметката за повторно откриване на помещението по стените.';

  @override
  String get architectZoneBoundaryOpen =>
      'Не е открито затворено помещение. Проверете стените за пролуки.';

  @override
  String get architectZoneCrossingRepairHint =>
      'Пресичанията ще се коригират при затваряне.';

  @override
  String get architectZoneBoundaryRepaired =>
      'Пресичанията на границите са коригирани.';

  @override
  String get architectSheets => 'Листове';

  @override
  String get architectModel => 'Модел';

  @override
  String get architectSheetName => 'Лист';

  @override
  String get architectSheetPlan => 'План';

  @override
  String get architectSheetAdd => 'Добави лист';

  @override
  String get architectSheetProperties => 'Свойства на листа';

  @override
  String get architectSheetPlace => 'Постави изглед';

  @override
  String get architectSheetEdit => 'Свойства';

  @override
  String get architectSheetDuplicate => 'Дублирай';

  @override
  String get architectSheetDelete => 'Изтрий';

  @override
  String get architectSheetLock => 'Заключи';

  @override
  String get architectSheetUnlock => 'Отключи';

  @override
  String get architectSheetTemplate => 'Антетка';

  @override
  String get architectDossier => 'Досие на проекта';

  @override
  String get architectDossierObjectName => 'Название на обекта';

  @override
  String get architectDossierClient => 'Възложител';

  @override
  String get architectDossierLocation => 'Местонахождение';

  @override
  String get architectDossierYear => 'Година';

  @override
  String get architectDossierDisciplines => 'Проектни специалности';

  @override
  String get architectDossierClientEmail => 'Имейл на възложителя';

  @override
  String get architectDossierClientPhone => 'Телефон на възложителя';

  @override
  String get architectDossierProjectNumber => 'Номер на проекта';

  @override
  String get architectDossierStudio => 'Студио / архитект';

  @override
  String get architectDossierStudioDetails => 'Контакти на студиото';

  @override
  String get architectDossierLogo => 'Лого';

  @override
  String get architectDossierLogoHint =>
      'Импортирай тъмно лого на светъл или прозрачен фон (PNG или JPG). Отпечатва се в черно.';

  @override
  String get architectDossierRemoveLogo => 'Премахни логото';

  @override
  String get architectDossierInvalidLogo =>
      'Изображението няма подходящи тъмни елементи или не може да се отвори.';

  @override
  String get architectTitleBlockClassic => 'Класическа';

  @override
  String get architectTitleBlockIso => 'Международна · ISO 7200';

  @override
  String get architectTitleBlockUs => 'САЩ · NCS';

  @override
  String get architectTitleBlockChina => 'Китай · GB/T 50001';

  @override
  String get architectTitleBlockBulgaria => 'България · Инвестиционен проект';

  @override
  String get architectTitleBlockIsoDescription =>
      'Идентификатор, дата на издаване, автор и одобрил.';

  @override
  String get architectTitleBlockUsDescription =>
      'Номера на проекта и листа, данни за издаване и печат.';

  @override
  String get architectTitleBlockChinaDescription =>
      'Обект, подобект, фаза и отделна колона за подписи. Надписите на листа са на китайски.';

  @override
  String get architectTitleBlockBulgariaDescription =>
      'Възложител, местонахождение, част, фаза, подпис и печат.';

  @override
  String get architectTitleEditLayout => 'Редактирай оформлението';

  @override
  String get architectTitleSeal => 'Печат на проектанта';

  @override
  String get architectTitleDrawing => 'Наименование на чертежа';

  @override
  String get architectTitleSheetNumber => 'Лист №';

  @override
  String get architectTitleSubproject => 'Подобект';

  @override
  String get architectTitleDiscipline => 'Проектна част';

  @override
  String get architectTitlePhase => 'Фаза';

  @override
  String get architectTitleRevision => 'Ревизия';

  @override
  String get architectTitleDocumentOwner => 'Собственик на документа';

  @override
  String get architectTitlePaperZhProject => '工程名称';

  @override
  String get architectTitlePaperZhDrawing => '图纸名称';

  @override
  String get architectTitlePaperZhNumber => '图号';

  @override
  String get architectTitlePaperZhScale => '比例';

  @override
  String get architectTitlePaperZhMixedScales => '见各图';

  @override
  String get architectTitlePaperZhUntitled => '未命名图纸';

  @override
  String get architectTitlePaperZhDesigner => '设计人';

  @override
  String get architectTitlePaperZhDate => '出图日期';

  @override
  String get architectTitlePaperZhStudio => '设计单位';

  @override
  String get architectTitlePaperZhProjectNumber => '工程编号';

  @override
  String get architectTitlePaperZhLogo => '标志';

  @override
  String get architectTitlePaperZhSeal => '执业印章';

  @override
  String get architectTitlePaperZhSubproject => '子项名称';

  @override
  String get architectTitlePaperZhDiscipline => '专业';

  @override
  String get architectTitlePaperZhPhase => '设计阶段';

  @override
  String get architectTitlePaperZhRevision => '版次';

  @override
  String get architectTitlePaperZhProjectLead => '项目负责人';

  @override
  String get architectTitlePaperZhDisciplineLead => '专业负责人';

  @override
  String get architectTitlePaperZhChecker => '校对';

  @override
  String get architectTitlePaperZhReviewer => '审核';

  @override
  String get architectTitlePaperZhApprover => '审定';

  @override
  String get architectTitlePaperZhName => '实名';

  @override
  String get architectTitlePaperZhSignature => '签名';

  @override
  String get architectTitleDocumentId => 'Идентификатор';

  @override
  String get architectTitleDocumentType => 'Вид документ';

  @override
  String get architectTitleProjectLead => 'Ръководител на проекта';

  @override
  String get architectTitleDisciplineLead => 'Ръководител по частта';

  @override
  String get architectTitleChecker => 'Проверил';

  @override
  String get architectTitleReviewer => 'Прегледал';

  @override
  String get architectTitleApprover => 'Одобрил';

  @override
  String get architectTitleSignerName => 'Име';

  @override
  String get architectTitleSignature => 'Подпис';

  @override
  String get architectTitleShowCaption => 'Покажи етикета на полето';

  @override
  String get architectTitleBold => 'Удебелен текст';

  @override
  String get architectSheetExport => 'Експорт PDF';

  @override
  String get architectExportTitle => 'Експорт';

  @override
  String get architectExportDxfViews => 'DXF чертежи';

  @override
  String get architectExportDxfSheets => 'DXF листове';

  @override
  String get architectExportIfc => 'IFC модел';

  @override
  String get architectExportChooseViews => 'Избери чертежи';

  @override
  String get architectExportIfcSchema => 'IFC версия';

  @override
  String get architectExportRun => 'Експортирай';

  @override
  String get architectExportPreparing => 'Подготовка…';

  @override
  String get architectExportFailed =>
      'Експортът не е завършен. Провери геометрията и избраните източници.';

  @override
  String get architectExportFileNotSaved => 'Файлът не е записан';

  @override
  String get architectExportFileInUse =>
      'Друга програма използва файла. Затвори го и експортирай отново или запази с друго име.';

  @override
  String get architectExportSaveHelp =>
      'Провери дали файлът е отворен и дали имаш право на запис. Опитай с друго име или папка.';

  @override
  String get architectExportComplete => 'Експортът е готов.';

  @override
  String get architectExportIfcHint =>
      'IFC запазва BIM класовете и материалите. Редактируемостта зависи и от настройките за импорт в Revit или Archicad.';

  @override
  String architectExportIfcReport(int parametric, int fallback) {
    return 'Параметрични: $parametric. Геометрични: $fallback.';
  }

  @override
  String get architectExportFallback =>
      'Точна геометрия; редактируемостта зависи от импорта.';

  @override
  String get architectExportProxy => 'Компонент без специализиран IFC клас.';

  @override
  String get architectExportSurfaceFallback =>
      'Повърхностно представяне; липсва затворен обем.';

  @override
  String get architectExportMissingGeometry =>
      'Няма геометрично тяло. Свойствата на елемента са запазени.';

  @override
  String get architectExportUnhostedOpening =>
      'Отвор без плоча за изрязване. Контурът и свойствата са запазени.';

  @override
  String architectExportElementFailed(String elementId) {
    return 'Невалидна геометрия на елемент $elementId.';
  }

  @override
  String get architectExportReport => 'Отчет';

  @override
  String get architectExportSave => 'Запази';

  @override
  String get architectSheetPrint => 'Печат';

  @override
  String get architectSheetPrintFailed =>
      'Печатът не завърши. Провери настройките на принтера и опитай отново.';

  @override
  String get architectSheetMissingSource =>
      'Липсва източник. Свържи или премахни чертежа преди експорт.';

  @override
  String get architectSheetMixedScales => 'Различни';

  @override
  String get architectSheetFormat => 'Формат';

  @override
  String get architectSheetCustom => 'Собствен';

  @override
  String get architectSheetWidth => 'Ширина (mm)';

  @override
  String get architectSheetHeight => 'Височина (mm)';

  @override
  String get architectSheetMargin => 'Поле (mm)';

  @override
  String get architectSheetNumber => 'Номер';

  @override
  String get architectSheetAuthor => 'Автор';

  @override
  String get architectSheetDate => 'Дата';

  @override
  String get architectSheetNameField => 'Име';

  @override
  String get architectSheetSave => 'Запази';

  @override
  String get architectSheetCancel => 'Отказ';

  @override
  String get architectSheetScale => 'Мащаб';

  @override
  String get architectSheetX => 'X (mm)';

  @override
  String get architectSheetY => 'Y (mm)';

  @override
  String get architectSheetAnchorX => 'Източник X';

  @override
  String get architectSheetAnchorY => 'Източник Y';

  @override
  String get architectSheetRotation => 'Завъртане (°)';

  @override
  String get architectSheetTitle => 'Показвай заглавие';

  @override
  String get architectSheetSource => 'Източник';

  @override
  String get architectSheetAlign => 'Подравни';

  @override
  String get architectSheetLeft => 'Вляво';

  @override
  String get architectSheetRight => 'Вдясно';

  @override
  String get architectSheetTop => 'Горе';

  @override
  String get architectSheetBottom => 'Долу';

  @override
  String get architectSheetSelect => 'Избери листове по реда за експорт';

  @override
  String get architectSheetInvalid =>
      'Въведи валидни положителни размери и поле в листа.';

  @override
  String get architectSheetExportFailed => 'Неуспешен PDF експорт.';

  @override
  String get architectSheetNoViews => 'Няма налични изгледи.';

  @override
  String get architectSheetAddCell => 'Добави поле';

  @override
  String get architectSheetField => 'Поле';

  @override
  String get architectSheetBorder => 'Рамка';

  @override
  String get architectSheetText => 'Текст';

  @override
  String get architectSheetPlacementTextHint =>
      'Размерите са в милиметри при 1:50 и се мащабират с чертежа. Нулирайте размер, за да използвате профила на проекта.';

  @override
  String get architectSheetProject => 'Проект';

  @override
  String get architectSheetDrawing => 'Чертеж';

  @override
  String get architectPrintPreview => 'Преглед за печат';

  @override
  String get architectAnnotationSettings => 'Означения';

  @override
  String get architectAnnotationSize => 'Размер на хартия (mm)';

  @override
  String get architectAnnotationReset => 'По профил';

  @override
  String get architectAnnotationProfile => 'Профил';

  @override
  String get architectAnnotationElement => 'Отделно означение';

  @override
  String get architectAnnotationOrdinary => 'Надписи';

  @override
  String get architectAnnotationDimension => 'Размери';

  @override
  String get architectAnnotationArea => 'Квадратури';

  @override
  String get architectAnnotationRoomName => 'Имена на помещения';

  @override
  String get architectAnnotationTitle => 'Заглавия';

  @override
  String get architectAnnotationTable => 'Таблици';

  @override
  String get architectAnnotationSymbol => 'Символи';

  @override
  String get architectAnnotationAxis => 'Координатни оси';

  @override
  String get architectAnnotationSection => 'Разрези и фасади';

  @override
  String get architectAnnotationOpening => 'Прозорци и врати';

  @override
  String get architectAnnotationSite => 'Съществуващи коти';

  @override
  String get architectAnnotationSiteAxes => 'Оси в ситуация';

  @override
  String get architectAnnotationLeaderNotes => 'Анотации със стрелка';

  @override
  String get architectAnnotationProjectLevels => 'Проектни коти';

  @override
  String get architectAnnotationContourLevels => 'Коти на хоризонтали';

  @override
  String get architectSheetSiteClearances => 'Отстояния';

  @override
  String get architectSheetFacadeLines => 'Фасадни линии';

  @override
  String get architectSheetParcelArea => 'Площ на парцела';

  @override
  String architectSiteHoleLevel(String level) {
    return 'ОТВОР $level';
  }

  @override
  String architectSiteProposedLevel(String level) {
    return 'ПР. $level';
  }

  @override
  String architectSiteExistingLevel(String level) {
    return 'СЪЩ. $level';
  }

  @override
  String architectSiteMajorContourLevel(String level) {
    return '$level [Г]';
  }

  @override
  String get architectAnnotationRooms => 'Помещения (№, име, m²)';

  @override
  String get architectSettingsTabGeneral => 'Основни';

  @override
  String get architectSettingsTabFonts => 'Текст при 1:50';

  @override
  String get architectLayoutFonts => 'Размери на текста при 1:50';

  @override
  String get architectLayoutFontsResetScale => 'Нулирай мащаба';

  @override
  String get architectLayoutFontsResetAll => 'Всички по подразбиране';

  @override
  String get architectSheetVisibility => 'Видимост';

  @override
  String get architectSheetAxes => 'Оси';

  @override
  String get architectSheetZones => 'Зони';

  @override
  String get architectSheetDimensions => 'Размери';

  @override
  String get architectSheetAnnotations => 'Текст';

  @override
  String get architectSheetMarkers => 'Маркери';

  @override
  String get architectSheetEmpty =>
      'Създай лист и постави план, разрез или фасада.';

  @override
  String get architectSheetSaveView => 'Запази изглед';

  @override
  String get architectSheetTemplateName => 'Име на шаблона';

  @override
  String architectAreaWithUnit(String unit) {
    return 'Площ ($unit²)';
  }

  @override
  String get architectSheetTemplateOverflow =>
      'Текстът излиза от полето в антетката. Увеличи полето преди експорт.';

  @override
  String get snapMidpointAlignment => 'По средна точка';

  @override
  String get architectComponentLibraryTitle => 'Библиотека';

  @override
  String get architectComponentStudioTitle => 'Компонентно студио';

  @override
  String get architectComponentStudioBtn => 'Код';

  @override
  String get architectCategorySanitary => 'Санитария';

  @override
  String get architectCategoryFurniture => 'Мебели';

  @override
  String get architectCategoryKitchen => 'Кухня';

  @override
  String get architectCategoryStorage => 'Съхранение';

  @override
  String get architectCategoryOffice => 'Офис';

  @override
  String get architectCategoryEquipment => 'Оборудване';

  @override
  String get architectCategoryLighting => 'Осветление';

  @override
  String get architectCategoryOutdoor => 'Екстериор';

  @override
  String get architectComponentRotateBtn => 'Завърти на 90° (R)';

  @override
  String get architectComponentSavedMsg =>
      'Обектът е запазен в потребителската библиотека!';

  @override
  String get architectComponentDelete => 'Изтрий от библиотеката';

  @override
  String get architectComponentDeleted =>
      'Компонентът е изтрит от библиотеката';

  @override
  String architectComponentDeleteConfirm(String name) {
    return 'Изтриване на „$name“ от библиотеката?';
  }

  @override
  String get architectComponentCompileBtn => 'Преглед';

  @override
  String get architectComponentSaveBtn => 'Запази';

  @override
  String get architectComponentTemplateHint => 'Избери шаблон...';

  @override
  String get architectComponentExportDartTooltip =>
      'Копирай Dart клас в клипборда';

  @override
  String get architectComponentExportDartMsg =>
      'Dart кодът е копиран в клипборда!';

  @override
  String get architect2dPlanSymbol => '2D Символ за план';

  @override
  String get architect3dSolidMesh => '3D Солиден меш';

  @override
  String get architectPlacementModeWall => 'До стена';

  @override
  String get architectPlacementModeFree => 'Свободно стоящ';

  @override
  String get architectLayerFurniture => 'Обзавеждане';

  @override
  String get architectComponentNoItems => 'Няма намерени елементи';

  @override
  String get architectFurnishing => 'Обзавеждане';

  @override
  String get architectLibrary => 'Библиотека';

  @override
  String get architectLibraryAll => 'Всички';

  @override
  String get architectLibrarySourceAll => 'Всички източници';

  @override
  String get architectLibraryBuiltIn => 'Служебни';

  @override
  String get architectLibraryCustom => 'Мои обекти';

  @override
  String get architectLibraryImport => 'Импорт JSON';

  @override
  String get architectLibraryImportHelp =>
      'Импортирайте параметричен обект (.json) с размери в метри. Прегледайте и запазете в студиото.';

  @override
  String get architectLibraryImportError =>
      'Обектът не може да бъде импортиран.';

  @override
  String get architectComponentInvalid =>
      'Проверете кода, размерите и поддържаните форми на обекта.';

  @override
  String get architectComponentCustomName => 'Потребителски обект';

  @override
  String get architectComponentCode => 'Код';

  @override
  String get architectComponentPreview => 'Преглед';

  @override
  String get architectComponentLockRatio => 'Заключи X:Y:Z';

  @override
  String get architectComponentLockRatioHelp =>
      'Промяната на един размер мащабира и трите с един и същ коефициент.';

  @override
  String get architectComponentDimensionError =>
      'Въведете размер от 0,1 до 10000 cm.';

  @override
  String get architectComponentDefaults => 'Начален размер';

  @override
  String get architectTemplateDesk => 'Бюро';

  @override
  String get architectTemplateBasin => 'Умивалник';

  @override
  String get architectComponentToiletWall => 'Конзолна тоалетна';

  @override
  String get architectComponentToiletFloor => 'Стояща тоалетна';

  @override
  String get architectComponentVanity => 'Шкаф с умивалник';

  @override
  String get architectComponentBathtub => 'Вана';

  @override
  String get architectComponentShower => 'Душ кабина';

  @override
  String get architectComponentBedDouble => 'Двойно легло';

  @override
  String get architectComponentBedSingle => 'Единично легло';

  @override
  String get architectComponentWardrobe => 'Гардероб';

  @override
  String get architectComponentDining => 'Маса със столове';

  @override
  String get architectComponentSofa => 'Диван';

  @override
  String get architectComponentDesk => 'Бюро';

  @override
  String get architectComponentKitchenBase => 'Долен шкаф';

  @override
  String get architectComponentKitchenSink => 'Шкаф с мивка';

  @override
  String get architectComponentFridge => 'Хладилник';

  @override
  String get architectComponentCooktop => 'Котлони с фурна';

  @override
  String get architectComponentExportJsonTooltip => 'Копирай JSON';

  @override
  String get architectComponentExportJsonMsg => 'JSON е копиран';

  @override
  String get architectComponentView2d => '2D изглед';

  @override
  String get architectComponentView3d => '3D изглед';

  @override
  String get architectApartment => 'Апартамент';

  @override
  String architectApartmentScheduleNumber(String number) {
    return 'Апартамент № $number';
  }

  @override
  String get architectRoom => 'Помещение';

  @override
  String get architectApartmentRooms => 'Помещения';

  @override
  String get architectUnassignedRooms => 'Без апартамент';

  @override
  String get architectApartmentAutoAssignment => 'Автоматично';

  @override
  String get architectApartmentNoRooms => 'Няма помещения в контура.';

  @override
  String get architectApartmentBoundaryHelp =>
      'Магнитът предпочита външното лице на ядрото на фасадните стени и оста на ядрото на вътрешните стени.';

  @override
  String get architectApartmentEditContour => 'Редакция на контура';

  @override
  String get architectApartmentGross => 'Площ по контур';

  @override
  String get architectApartmentNet => 'Чиста площ';

  @override
  String get architectApartmentRoomsHelp =>
      'Помещенията се включват автоматично според най-голямата обща площ с апартамента. Всяко помещение се отчита изцяло само веднъж. При равни площи се запазва текущият апартамент. Помещенията извън всички апартаменти остават без апартамент.';

  @override
  String get architectLineJoinSuccess => 'Линиите са свързани';

  @override
  String get architectLineJoinIncompatible => 'Линиите не могат да се свържат';

  @override
  String get architectLineJoinSelectSecond =>
      'Изберете втора линия за свързване';

  @override
  String get architectLineEditRejected => 'Линията трябва да е поне 1 mm.';

  @override
  String get architectLineStyle => 'Вид линия';

  @override
  String get architectLineSolid => 'Непрекъсната';

  @override
  String get architectLineDashed => 'Прекъсната';

  @override
  String get architectLineShortDashed => 'Къси тирета';

  @override
  String get architectLineLongDashed => 'Дълги тирета';

  @override
  String get architectLineDotted => 'Точкова';

  @override
  String get architectLineSparseDotted => 'Редки точки';

  @override
  String get architectLineDashDot => 'Тире–точка';

  @override
  String get architectLineDashDoubleDot => 'Тире–две точки';

  @override
  String get architectLineLongDashDot => 'Дълго тире–точка';

  @override
  String get architectLineLongShortDash => 'Дълго–късо тире';

  @override
  String get architectLineDoubleDashDot => 'Две тирета–точка';

  @override
  String get architectLinePatternEditor => 'Собствена шарка';

  @override
  String get architectLineDeleteConfirmTitle => 'Изтриване на стил линия';

  @override
  String architectLineDeleteConfirmPrompt(String name) {
    return 'Изтриване на къстъм стил линия „$name“?';
  }

  @override
  String get architectLineStyleDeleted => 'Стилът линия е изтрит.';

  @override
  String get architectLineDash => 'Тире';

  @override
  String get architectLineGap => 'Пауза';

  @override
  String get architectLinePatternHint =>
      'Тирета, паузи и символи. Размерите са върху листа.';

  @override
  String get architectLinePatternRange => 'Въведете 0.1–100 mm.';

  @override
  String get architectLinePatternAdd => 'Добави двойка';

  @override
  String get architectLinePatternRemove => 'Премахни двойка';

  @override
  String get architectLinePowerLine => 'Далекопровод';

  @override
  String get architectLineSymbol => 'Символ';

  @override
  String get architectLineSymbolNone => 'Без';

  @override
  String get architectLineSymbolLightning => 'Светкавица';

  @override
  String get architectLineSymbolCircle => 'Кръг';

  @override
  String get architectLineSymbolSquare => 'Квадрат';

  @override
  String get architectLineSymbolTriangle => 'Триъгълник';

  @override
  String get architectLineSymbolDiamond => 'Ромб';

  @override
  String get architectLineSymbolCross => 'Кръст';

  @override
  String get architectLineSymbolArrow => 'Стрелка';

  @override
  String get architectLineSymbolChevron => 'Шеврон';

  @override
  String get architectLineSymbolCustom => 'Собствена форма';

  @override
  String get architectLineSymbolSettings => 'Поставяне';

  @override
  String get architectLineSymbolDraw => 'Редактирай формата';

  @override
  String get architectLineSymbolSize => 'Размер';

  @override
  String get architectLineSymbolSpacing => 'Повторение';

  @override
  String get architectLineSymbolFollow => 'По посоката на линията';

  @override
  String get architectLineSymbolClearLine => 'Пауза около знака';

  @override
  String get architectLineSymbolDrawHint =>
      'Поставете възли или рисувайте свободно. Може да добавяте отделни щрихи.';

  @override
  String get architectLineSymbolPoints => 'С възли';

  @override
  String get architectLineSymbolFreehand => 'Свободно';

  @override
  String get architectToolHatch => 'Щриховка';

  @override
  String architectSelectionHatchesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count щриховки',
      one: '1 щриховка',
    );
    return '$_temp0';
  }

  @override
  String get architectHatchPattern => 'Шарка';

  @override
  String get architectHatchCustom => 'Собствена щриховка';

  @override
  String get architectHatchHint =>
      'Слоеве от линии или символи. Стъпката и размерите са в mm върху листа.';

  @override
  String get architectHatchDiagonal => 'Диагонална';

  @override
  String get architectHatchReverseDiagonal => 'Обратна диагонална';

  @override
  String get architectHatchHorizontal => 'Хоризонтална';

  @override
  String get architectHatchVertical => 'Вертикална';

  @override
  String get architectHatchCross => 'Мрежа';

  @override
  String get architectHatchDiagonalCross => 'Кръстосана';

  @override
  String get architectHatchBrick => 'Тухли';

  @override
  String get architectHatchConcrete => 'Бетон';

  @override
  String get architectHatchDots => 'Точки';

  @override
  String get architectHatchEarth => 'Почва';

  @override
  String get architectHatchScale => 'Мащаб';

  @override
  String get architectHatchBorder => 'Контур';

  @override
  String architectHatchLayer(int number) {
    return 'Слой $number';
  }

  @override
  String get architectHatchAddLayer => 'Добави слой';

  @override
  String get architectHatchSpacing => 'Стъпка';

  @override
  String get architectHatchPhase => 'Отместване';

  @override
  String get architectHatchShift => 'Разминаване';

  @override
  String get architectHatchSymbolsOnly => 'Само символи';

  @override
  String get architectHatchFinish => 'Завърши';

  @override
  String get architectHatchDrawHint =>
      'Поставете поне три възела и затворете контура.';

  @override
  String get architectLineHatchBrickJoint => 'Фуги';

  @override
  String get architectLineHatchAggregate => 'Камъчета';

  @override
  String get architectLineHatchGrain => 'Зърна';

  @override
  String get architectLineHatchDots => 'Точки';

  @override
  String get architectLineHatchEarth => 'Почва';

  @override
  String get architectLineSymbolNewStroke => 'Нов щрих';

  @override
  String get architectLineSymbolCloseStroke => 'Затвори щриха';

  @override
  String architectLineSymbolRange(String minimum, String maximum, String unit) {
    return 'Въведете от $minimum до $maximum $unit.';
  }

  @override
  String get architectViewUnlimited => 'Без ограничение';

  @override
  String get architectViewDepth => 'Обхват';

  @override
  String get architectViewDepthInvalid => 'Въведи крайно разстояние поне 1 cm.';

  @override
  String get architectDrainageTitle => 'Отводняване';

  @override
  String get architectDrainageGutter => 'Улук';

  @override
  String get architectDrainagePipes => 'Водосточни тръби';

  @override
  String get architectDrainagePipe => 'ВТ';

  @override
  String get architectDrainageSmart => 'Смарт ВТ';

  @override
  String get architectDrainageProfile => 'Профил';

  @override
  String get architectDrainageHalfRound => 'Полукръгъл';

  @override
  String get architectDrainageBox => 'Правоъгълен';

  @override
  String get architectDrainageMaterial => 'Материал';

  @override
  String get architectDrainageSteel => 'Поцинкована стомана';

  @override
  String get architectDrainageAluminium => 'Алуминий';

  @override
  String get architectDrainagePvc => 'PVC';

  @override
  String get architectDrainageCopper => 'Мед';

  @override
  String get architectDrainageWidth => 'Ширина';

  @override
  String get architectDrainageDepth => 'Дълбочина';

  @override
  String get architectDrainageAdd => 'Добави ВТ';

  @override
  String get architectDrainagePlace => 'Посочи в плана';

  @override
  String get architectDrainagePrompt => 'Посочи място върху стрехата.';

  @override
  String get architectDrainageOffset => 'От началото на стрехата';

  @override
  String get architectDrainageDiameter => 'Диаметър';

  @override
  String get architectDrainageClearance => 'От фасадата';

  @override
  String get architectDrainageOutlet => 'Кота на изхода';

  @override
  String get architectDrainageBend => 'Ъгъл на колената';

  @override
  String get architectDrainageFacade => 'Фасада';

  @override
  String get architectDrainageWall => 'Стена';

  @override
  String get architectDrainageAuto => 'Автоматично';

  @override
  String get architectDrainageWaypoints => 'Междинни точки';

  @override
  String get architectDrainageWaypointsHelp =>
      'Празно: автоматично трасе. За ръчно: един ред за точка — отместване навътре; абсолютна кота (m), отгоре надолу.';

  @override
  String get architectDrainageInvalid => 'Невалидна стойност.';

  @override
  String get architectDrainageReady => 'Трасето е свободно.';

  @override
  String get architectDrainageNoFacade => 'Не е намерена фасада. Избери стена.';

  @override
  String get architectDrainageBlocked =>
      'Недостатъчно място за трасе. Промени мястото или междинните точки.';

  @override
  String get architectDrainageOutside => 'Мястото е извън свободната стреха.';

  @override
  String get architectDrainageNoRoof => 'Първо създай покрив.';

  @override
  String get architectRoofTimberTab => 'Конструкция';

  @override
  String get architectViewStep => 'Добави чупка';

  @override
  String get architectViewEditHint =>
      'Преместете краищата, чупките или далечната граница и приложете.';

  @override
  String get architectViewDepthBehindSteps =>
      'Поставете далечната граница след всички сегменти.';

  @override
  String get architectViewStraight => 'Изправи';

  @override
  String get architectViewStepHint =>
      'Посочете точка до маркера за мястото и отместването на чупката. Повторете „Добави чупка“ за още сегменти.';

  @override
  String get stairConstruction => 'Конструкция';

  @override
  String get stairSteel => 'Стомана';

  @override
  String get stairTreadThickness => 'Дебелина на стъпалото';

  @override
  String get stairStringerWidth => 'Ширина на косоура/тетивата';

  @override
  String get stairStringerDepth => 'Височина на косоура/тетивата';

  @override
  String get architectHatchWood => 'Дърво';

  @override
  String get architectHatchMetal => 'Метал';

  @override
  String get architectHatchGenerator => 'Генератор на модел';

  @override
  String get architectHatchGeneratorHint =>
      'Начертай мотив с отсечки. Задай размер и разстояние между редовете; прегледът се обновява при чертане.';

  @override
  String get architectSketchOrtho => 'Ортогонални линии';

  @override
  String get architectSketchPreview => 'Преглед на повторението';

  @override
  String get architectTerrain => 'Линия терен';

  @override
  String get architectTerrainHint =>
      'Поставяй точки отляво надясно. Потвърди, за да скриеш сградата под линията в тази фасада.';

  @override
  String get architectRoofPitchEdit => 'Наклон на покрив';

  @override
  String get architectRoofPitchHint =>
      'Мести зелената точка за наклона; тя прилепва към съседния покрив. Натисни върху ската за неподвижна ос. Приближавай с два пръста или колелцето на мишката.';

  @override
  String get architectRoofPitchAxis => 'Ос при стрехата';

  @override
  String get architectStrokeWeight => 'Дебелина на линия';

  @override
  String get architectCutOpening => 'Изрежи отвор';

  @override
  String get architectCutOpeningHint =>
      'Очертайте затворен контур вътре в избрания елемент и потвърдете.';

  @override
  String get architectCutOpeningInvalid =>
      'Отворът трябва да е вътре в елемента, без да докосва границата му или друг отвор.';

  @override
  String get architectHatchAutoHint =>
      'Запълване: посочете вътре в затворен контур.';

  @override
  String get architectHatchAutoFailed =>
      'Не е намерен затворен контур. Затворете границата или я очертайте ръчно.';

  @override
  String get appSettingsTitle => 'Настройки';

  @override
  String get uiSettingsCategory => 'UI';

  @override
  String get contextMenuTitle => 'Контекстно меню';

  @override
  String get contextMenuLayout => 'Подредба';

  @override
  String get contextMenuCircle => 'Постоянен кръг';

  @override
  String get contextMenuGrid => 'Постоянна решетка';

  @override
  String get contextMenuCombination => 'Комбинация';

  @override
  String get contextMenuDefault => 'Стандартна';

  @override
  String get contextMenuSaveAs => 'Нова комбинация';

  @override
  String get contextMenuEdit => 'Редактирай';

  @override
  String get contextMenuName => 'Име';

  @override
  String get contextMenuEmpty => 'Празно';

  @override
  String get contextMenuMore => 'Още';

  @override
  String get contextMenuAssignHint =>
      'Посочете място, за да изберете команда. Ако тя вече присъства, двете места се разменят. Останалите команди са в „Още“.';

  @override
  String contextMenuPage(int page, int total) {
    return 'Още команди: страница $page от $total. Натиснете за следващата.';
  }

  @override
  String get uiSettingsSaveFailed =>
      'Настройките не могат да се запазят. Опитайте отново.';

  @override
  String get architectViewVisibility => 'Видимост';

  @override
  String get architectSectionVisibility => 'Видимост в разрез';

  @override
  String get architectSectionProjectRules => 'За проекта';

  @override
  String get architectSectionViewRules => 'Този разрез';

  @override
  String get architectSectionInherit => 'По проекта';

  @override
  String get architectSectionCutAndView => 'Разрез и изглед';

  @override
  String get architectSectionCutOnly => 'Само разрез';

  @override
  String get architectSectionHidden => 'Скрито';

  @override
  String get architectSectionVisibilityHelp =>
      'Настройките за проекта важат за всички разрези, освен ако конкретен разрез има изключение. „Само разрез“ показва действителното сечение с разрезната равнина и пропуска изгледа зад нея. 3D и фасадите запазват обичайната си видимост.';

  @override
  String get bimGroup => 'Групирай';

  @override
  String get bimUngroup => 'Разгрупирай';

  @override
  String get bimEditGroup => 'Редактирай групата';

  @override
  String get bimInsideGroup => 'В група';

  @override
  String get bimGroupDone => 'Готово';

  @override
  String get bimGroupLabel => 'Група';

  @override
  String get bimOffsetDistance => 'Разстояние';

  @override
  String get bimOffsetCopy => 'Създай копие (запази оригинала)';

  @override
  String get bimOffsetByLine => 'Отместване по линия';

  @override
  String get bimOffsetSide => 'Посочи страна';

  @override
  String get bimOffsetInvalid =>
      'Невъзможен офсет. Провери избора, разстоянието и страната.';

  @override
  String get bimOffsetHelp =>
      'Въведи разстояние и посочи страна. Копие създава успоредни елементи; без отметката променя избраните. Свързаните отсечки се срещат в общи ъгли. Отворите в затворени контури се запазват. Копие на цяла група създава нова група; при редактиране на група копията остават в нея. За разклонени вериги или групи с текстове и символи избери приложимите отсечки без разклонение чрез Редактирай групата. За стени разстоянието е между осите на ядрата независимо от водещата линия за чертане.';

  @override
  String get architectToolFloorDrain => 'Сифон';

  @override
  String get architectDrainRound => 'Кръгъл';

  @override
  String get architectDrainLinear => 'Линеен';

  @override
  String get architectDrainSlope => 'Наклон';

  @override
  String get architectDrainDiameter => 'Диаметър';

  @override
  String get architectDrainLength => 'Дължина';

  @override
  String get architectDrainWidth => 'Ширина';

  @override
  String get architectDrainFromRoom => 'Помещение';

  @override
  String get architectDrainOutline => 'Контур';

  @override
  String get architectDrainHint =>
      'Кликни първата точка или зеленото тикче за потвърждение на пода. Дръпни дръжката, за да преместиш сифона.';

  @override
  String get architectDrainOutsideFloor => 'Сифонът е извън пода';

  @override
  String get architectDrainNearDoor => 'Сифонът е близо до врата';

  @override
  String get architectDrainRoomNotFound => 'Тук няма затворено помещение';

  @override
  String get architectDrainInvalid => 'Сифонът не може да се постави тук';

  @override
  String architectSelectionDrainsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count сифона',
      one: '1 сифон',
    );
    return '$_temp0';
  }

  @override
  String get architectComponentLinearDrain => 'Линеен сифон';

  @override
  String get architectComponentFloorDrain => 'Подов сифон';

  @override
  String get architectFloorDrainLibraryDesc =>
      'Чертане на под с наклони и коти към сифон';

  @override
  String get architectCategoryViews => 'Изгледи';

  @override
  String get architectToolSection => 'Разрез';

  @override
  String get architectToolElevation => 'Фасада';

  @override
  String get architectOpenView => 'Отвори изглед';

  @override
  String get architectOpenSection => 'Отвори разрез';

  @override
  String get architectOpenElevation => 'Отвори фасада';

  @override
  String get architectViewRename => 'Преименувай';

  @override
  String get architectSectionHint => 'Две точки → посока';

  @override
  String get architectElevationHint => 'Две точки → посока';

  @override
  String get architectSelectModeRect => 'Рамка';

  @override
  String get architectSelectModePolygon => 'Полигон';

  @override
  String get architectSelectMarqueeHint =>
      'Посочи срещуположни ъгли за селекция';

  @override
  String get architectSelectFinish => 'Селектирай';

  @override
  String get architectFillSolid => 'Плътно';

  @override
  String get architectDrawingColor => 'Цвят';

  @override
  String get architectColorGeneral => 'Основни';

  @override
  String get architectColorBgOup => 'България · ОУП';

  @override
  String get architectColorBgPup => 'България · ПУП';

  @override
  String get architectColorGermany => 'Германия · PlanZV';

  @override
  String get architectColorSearch => 'Код или име';

  @override
  String get architectColorCustom => 'Собствен';

  @override
  String get architectColorOpacity => 'Непрозрачност';

  @override
  String get architectColorInfo => 'За палитрата';

  @override
  String get architectColorHexError => 'Въведете шест шестнадесетични цифри.';

  @override
  String get architectColorApprox =>
      'Екранните цветове са приблизителни. RAL кодът се пази отделно; за точно съвпадение при печат използвайте калибрирана палитра.';

  @override
  String get architectColorBgInfo =>
      'Наредба № 8, приложение № 2: таблица 1 за ОУП, таблица 2 за ПУП. + и ++ означават изсветляване, − означава потъмняване. Палитрата съдържа цветове, а пълните условни знаци може да изискват контури, ивици и надписи. За ПУП оцветяването на зоните е за ПРЗ/ПЗ.';

  @override
  String get architectColorDeInfo =>
      'Цветови групи за FNP/B-Plan по PlanZV. Наредбата задава цветови наименования, а не задължителни RGB или RAL кодове. Нюансите тук са работни приближения; пълните означения включват и линии, щрихи и надписи.';

  @override
  String get architectColorBlack => 'Черно';

  @override
  String get architectColorWhite => 'Бяло';

  @override
  String get architectColorGray => 'Сиво';

  @override
  String get architectColorRed => 'Червено';

  @override
  String get architectColorBlue => 'Синьо';

  @override
  String get architectColorGreen => 'Зелено';

  @override
  String get architectColorYellow => 'Жълто';

  @override
  String get architectColorOrange => 'Оранжево';

  @override
  String get architectColorResidential => 'Жилищни функции';

  @override
  String get architectColorPublicServices => 'Обществено обслужване';

  @override
  String get architectColorIndustrial => 'Производствени дейности';

  @override
  String get architectColorStorage => 'Складови дейности';

  @override
  String get architectColorGreenSpace => 'Озеленяване';

  @override
  String get architectColorArable => 'Ниви';

  @override
  String get architectColorPerennial => 'Трайни насаждения';

  @override
  String get architectColorUncultivated => 'Необработваеми земи';

  @override
  String get architectColorForest => 'Гори';

  @override
  String get architectColorRecreationalForest => 'Рекреационни гори';

  @override
  String get architectColorWater => 'Водни площи';

  @override
  String get architectColorTransport => 'Транспорт';

  @override
  String get architectColorUtilities => 'Техническа инфраструктура';

  @override
  String get architectColorHousingLowHigh => 'Жилищни зони · Жм/Жг';

  @override
  String get architectColorHousingMediumComplex => 'Жилищни зони · Жс/Жк';

  @override
  String get architectColorVillas => 'Вилни зони · фон';

  @override
  String get architectColorSpecialPurpose => 'Специално предназначение';

  @override
  String get architectColorCulturalLand => 'Терени на културното наследство';

  @override
  String get architectColorPrimaryRoad => 'Първостепенни улици';

  @override
  String get architectColorSecondaryRoad => 'Второстепенни улици';

  @override
  String get architectColorCollectingRoad => 'Събирателни улици';

  @override
  String get architectColorServingRoad => 'Обслужващи улици и паркинги';

  @override
  String get architectColorPedestrian => 'Тротоари и пешеходни площи';

  @override
  String get architectColorHousingExisting => 'Жилищни сгради · съществуващи';

  @override
  String get architectColorHousingNew => 'Жилищни сгради · нови';

  @override
  String get architectColorPublicExisting => 'Обществени сгради · съществуващи';

  @override
  String get architectColorPublicNew => 'Обществени сгради · нови';

  @override
  String get architectColorHeritageBuilding => 'Сгради · културни ценности';

  @override
  String get architectColorMixedUse => 'Смесено предназначение';

  @override
  String get architectColorSpecialUse => 'Специални строителни територии';

  @override
  String get architectColorRailway => 'Железопътни терени';

  @override
  String get architectColorAgriculture => 'Земеделски площи';

  @override
  String get architectRotationPivot => 'Избери център';

  @override
  String get architectRotationReference => 'Избери точка от елемента';

  @override
  String get architectRotationTarget => 'Избери ъгъл';

  @override
  String get architectRotationPickPivot => 'Избери друг център';

  @override
  String get architectMirrorPickAnchor => 'Избери друга опорна точка';

  @override
  String get architectViewChooseArrow => 'Избери стрелка';

  @override
  String get architectVisibleInSection => 'Видим в разрез';

  @override
  String architectViewDirectionSide(int side) {
    return 'Посока на гледане $side';
  }

  @override
  String get wallPickerTitle => 'Стени';

  @override
  String get wallCategoryExterior => 'Външни';

  @override
  String get wallCategoryInterior => 'Вътрешни';

  @override
  String get wallCategoryParapet => 'Парапети';

  @override
  String get wallFavorites => 'Любими';

  @override
  String get wallFavoriteToggle => 'Любим тип';

  @override
  String get wallPickerSearch => 'Тип, материал, дебелина';

  @override
  String get wallPickerEmpty => 'Няма резултати';

  @override
  String wallVariantCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count варианта',
      one: '1 вариант',
    );
    return '$_temp0';
  }

  @override
  String get wallVariant => 'Вариант';

  @override
  String get wallNewVariant => 'Нов вариант';

  @override
  String get wallTypesShort => 'Типове';

  @override
  String get wallNoInsulation => 'Без изолация';

  @override
  String get wallParapetCap => 'С шапка';

  @override
  String get wallParapetHandrail => 'С ръкохват';

  @override
  String wallMaterialThickness(String material, String thickness) {
    return '$material $thickness';
  }

  @override
  String get wallNewTypeScope => 'Нов тип · съществуващите стени се запазват';

  @override
  String get wallOptionalName => 'Незадължително';

  @override
  String get wallSaveToCatalog => 'Запази като тип';

  @override
  String get wallLayerDetails => 'Данни за слоя';

  @override
  String get wallTypeDetails => 'Данни за типа';

  @override
  String get wallLayerPosition => 'Позиция';

  @override
  String wallLayerBefore(String layer) {
    return 'Преди $layer';
  }

  @override
  String get wallLayerAtEnd => 'Накрая';

  @override
  String get wallLayerMaterial => 'Материал';

  @override
  String get wallLayerCoatings => 'Покрития';

  @override
  String get wallCopyFinish => 'Копирай A → B';

  @override
  String get wallCopyFinishHelp =>
      'Копирай покритията от A към непокритата страна B';

  @override
  String get wallLayerCoreError =>
      'Ядрото трябва да е непрекъснато и от основни материали.';

  @override
  String get wallDrawingMode => 'Режим на чертане';

  @override
  String get wallParapetDefaultHeight => 'Височина по подразбиране';

  @override
  String get wallCreate => 'Създай';

  @override
  String get wallLayerLimit => 'Допускат се до 20 слоя.';

  @override
  String get wallInvalidHeight => 'Въведете положителна височина.';

  @override
  String wallParapetGroup(String finish, String material) {
    return '$finish · $material';
  }

  @override
  String get roofUiShape => 'Форма';

  @override
  String get roofUiAssembly => 'Състав';

  @override
  String get roofUiDetails => 'Детайли';

  @override
  String get roofUiSettings => 'Настройки';

  @override
  String get roofUiMethod => 'Начин';

  @override
  String get roofUiOnlyPlane => 'Този скат';

  @override
  String roofUiWholeRoof(int count) {
    return 'Покривът ($count)';
  }

  @override
  String get roofUiNewScope => 'За нови покриви';

  @override
  String get roofUiSaveDefaults => 'За следващите покриви';

  @override
  String get roofSaveLibrary => 'Запази в библиотеката';

  @override
  String get roofDeleteLibrary => 'Изтрий от библиотеката';

  @override
  String get roofLibrarySaved => 'Покривният състав е запазен в библиотеката.';

  @override
  String get roofLibraryDeleted =>
      'Покривният състав е изтрит от библиотеката.';

  @override
  String roofDeleteConfirm(String name) {
    return 'Изтриване на „$name“ от личната библиотека?';
  }

  @override
  String get roofCustomNamePrompt => 'Име на състава';

  @override
  String get roofUiScopeHelp =>
      'Променят се само редактираните полета. Местата на тръбите остават към своя скат.';

  @override
  String get roofUiIndependentHelp =>
      'Промяната на един наклон прави ската независим.';

  @override
  String get roofUiPreview => 'Схема';

  @override
  String get roofUiPreviewHelp =>
      'Сечението следва текущите настройки. Докоснете за мащабиране.';

  @override
  String get roofUiNumericInvalid => 'Въведете валидна стойност.';

  @override
  String get roofUiLayerPosition => 'Позиция';

  @override
  String roofUiBeforeLayer(String layer) {
    return 'Преди $layer';
  }

  @override
  String get roofUiLayerEnd => 'Накрая';

  @override
  String get roofUiAbove => 'Над ребрата';

  @override
  String get roofUiBetween => 'Между ребрата';

  @override
  String get roofUiBelow => 'Под ребрата';

  @override
  String get roofUiLayerActions => 'Действия за слоя';

  @override
  String get roofUiLayerEdit => 'Слой';

  @override
  String get roofUiStructureZone => 'Конструктивна зона';

  @override
  String get roofUiInsulationFit =>
      'Изолацията между ребрата надвишава височината им.';

  @override
  String get roofUiParallelZone =>
      'Използвайте един запис за зоната на ребрата и изолацията между тях.';

  @override
  String get roofUiAutoBreak => 'Автоматично пречупване';

  @override
  String roofUiPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count точки',
      one: '1 точка',
    );
    return '$_temp0';
  }

  @override
  String get roofUiAutoPreview => 'Нов покрив';

  @override
  String get roofUiAddRoof => 'Добави';

  @override
  String roofUiReplaceRoof(int index, int count) {
    return 'Замени покрив $index ($count)';
  }

  @override
  String get roofUiCreate => 'Създай';

  @override
  String get roofUiReplace => 'Замени';

  @override
  String get roofUiTarget => 'Прилагане';

  @override
  String roofUiGeneratedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ската',
      one: '1 скат',
    );
    return '$_temp0';
  }

  @override
  String get roofUiReviewHelp => 'Останалите покриви се запазват.';

  @override
  String get roofUiUntouched => 'Запази текущото';

  @override
  String roofUiReplaceFloor(int count) {
    return 'Всички на етажа ($count)';
  }

  @override
  String get roofUiNewLegend => 'Нов';

  @override
  String get roofUiKeptLegend => 'Запазени';

  @override
  String get architectHatchTransformHelp =>
      'Плъзнете за посока и мащаб на щриховката. Мащабът се захваща през 10%, а посоката — през 45°.';

  @override
  String get wallSystem => 'Система';

  @override
  String get wallSystemLayered => 'Слоеста';

  @override
  String get wallSystemLogs => 'Трупи';

  @override
  String get wallSystemFrame => 'Гипсокартон';

  @override
  String get wallSystemPanels => 'Термопанели';

  @override
  String get wallMaterialSteel => 'Стомана';

  @override
  String get wallMaterialPir => 'PIR';

  @override
  String get wallLogOverlap => 'Застъпване (%)';

  @override
  String get wallLogTail => 'Издаване (× диаметър)';

  @override
  String get wallLogPitch => 'Височина на реда';

  @override
  String get wallStudSpacing => 'Стъпка на профилите';

  @override
  String get wallStudWidth => 'Ширина на профила';

  @override
  String get wallMetalThickness => 'Дебелина на метала';

  @override
  String get wallCavityInsulation => 'Вата в кухината';

  @override
  String get wallSupportDepth => 'Подконструкция';

  @override
  String get wallPanelModule => 'Ширина на панела';

  @override
  String get wallPanelMount => 'Монтаж';

  @override
  String get wallPanelInFront => 'Пред колоните';

  @override
  String get wallPanelBetween => 'Между колоните';

  @override
  String get wallPanelsHorizontal => 'Хоризонтални панели';

  @override
  String get wallSystemInvalid => 'Проверете размерите на системата.';

  @override
  String get wallSystemStraightOnly => 'Тази система използва прави стени.';

  @override
  String get wallLogHelp =>
      'В план се показва номиналният диаметър. Разрезите и 3D запазват кръглите трупи, застъпването и разминатите редове в ъглите.';

  @override
  String get wallFrameHelp =>
      'Плоскостите, профилите и ватата имат отделни размери.';

  @override
  String get wallPanelHelp =>
      'Панелът и подконструкцията имат отделни дебелини. Опорите се закрепват към избраните лица на колоните.';

  @override
  String get wallColumnSupports => 'Опори към колони';

  @override
  String get wallMountingOffset => 'Монтажен отстъп';

  @override
  String get wallMissingSupports =>
      'Липсва опорна колона. Изберете заместител.';

  @override
  String get wallLogCasing => 'Обсада на отвори';

  @override
  String get wallLogCasingWidth => 'Ширина на обсадата';

  @override
  String get wallLogSettlement => 'Място за слягане';

  @override
  String get architectRoofPresetLogTimber => 'Дървен · трупи';

  @override
  String get wallLogDiameter => 'Диаметър';

  @override
  String get wallRemoveMissingSupports => 'Премахни липсващите';

  @override
  String get roofPanelPitched => 'Термопанели · скатен';

  @override
  String get roofPanelMembrane => 'Термопанели · мембрана';

  @override
  String get roofPanelThickness => 'Панел';

  @override
  String get roofPanelSkin => 'Обшивка';

  @override
  String get roofPanelModule => 'Модул';

  @override
  String get roofPanelRib => 'Височина на профила';

  @override
  String get roofPanelMinSlope => 'Мин. наклон';

  @override
  String get roofPanelFrame => 'Метална конструкция';

  @override
  String get roofPanelBeamDepth => 'Височина на гредата';

  @override
  String get roofPanelBeamWidth => 'Ширина на гредата';

  @override
  String get roofPanelWeb => 'Стебло';

  @override
  String get roofPanelFlange => 'Пояс';

  @override
  String get roofPanelFramesSpacing => 'Стъпка на рамките';

  @override
  String get roofPanelPurlinDepth => 'Височина на столицата';

  @override
  String get roofPanelPurlinWidth => 'Пояс на столицата';

  @override
  String get roofPanelPurlinMetal => 'Метал на столицата';

  @override
  String get roofPanelPurlinSpacing => 'Стъпка на столиците';

  @override
  String get roofPanelCutback => 'Отдръпване на ядрото';

  @override
  String get roofPanelUpstand => 'Борд';

  @override
  String get roofPanelInvalid =>
      'Проверете размерите на панела и конструкцията.';

  @override
  String get roofPanelSlopeInvalid =>
      'Наклонът е под минимума за избраната система.';

  @override
  String get roofPanelHelp =>
      'Цели панели по ската върху Z-столици и I-греди. Размерите и минималният наклон се задават за избраната система.';

  @override
  String get roofPanelColumns => 'Опорни колони';

  @override
  String get roofGutterPosition => 'Разположение';

  @override
  String get roofGutterExternal => 'Външен';

  @override
  String get roofGutterInternal => 'Вътрешен';

  @override
  String get roofGutterInternalHelp =>
      'Открито кутиеобразно корито в края на покрива. Тръбата се спуска вертикално; при пресичане с конструкцията е нужен друг изход или отвор.';

  @override
  String get architectOffsetOuterContour => 'Външен контур';

  @override
  String get architectOffsetInnerContour => 'Контур на отвор';

  @override
  String get architectOffsetContourHint =>
      'Офсет на всички отсечки на избрания контур. Положителните стойности го разширяват, отрицателните го свиват.';

  @override
  String get architectToolPan => 'Навигация';

  @override
  String get architectSelectionClear => 'Изчисти';

  @override
  String get architectSelectRectangleHint =>
      'Посочи два срещуположни ъгъла или издърпай рамка. Два пръста преместват изгледа.';

  @override
  String get architectSelectPolygonHint =>
      'Постави точки и затвори полигона с първата точка или с отметката.';

  @override
  String get architectCategoryEdit => 'Избор';

  @override
  String get architectSelectReplace => 'Замени';

  @override
  String get architectSelectAdd => 'Добави';

  @override
  String get architectSelectRemove => 'Премахни';

  @override
  String get architectSelectCrossing => 'Пресича';

  @override
  String get architectSelectContained => 'Вътре';

  @override
  String get architectSelectCrossingHelp =>
      'Избира елементите вътре или пресичащи границата на селекцията.';

  @override
  String get architectSelectContainedHelp =>
      'Избира само елементите изцяло вътре в границата на селекцията.';

  @override
  String architectSelectPreviewCount(int count) {
    return 'След избора: $count';
  }

  @override
  String wallLogSize(String size) {
    return 'Диаметър $size';
  }

  @override
  String get wallChooseType => 'Избор на тип';

  @override
  String get wallSystemOptions => 'Детайли на конструкцията';

  @override
  String architectDrawSelectedType(String tool) {
    return 'Започни чертане: $tool';
  }

  @override
  String get architectToolComponent => 'Обект';

  @override
  String get architectProjectionLoading => 'Изчисляване на изгледа…';

  @override
  String get architectProjectionLoadFailed => 'Изгледът не може да се изчисли.';

  @override
  String get wallMaterialAeratedConcrete => 'Газобетон';

  @override
  String get wallAutomatic => 'Авто';

  @override
  String get wallManual => 'Ръчно';

  @override
  String get wallExteriorSideLabel => 'Външна страна';

  @override
  String get wallLocationAutoHelp =>
      'Определя предназначението по затворените контури на етажа.';

  @override
  String get wallSideAutoHelp =>
      'Насочва външната страна навън. Ръчното обръщане запазва избраната страна.';

  @override
  String get wallTypeLocationHint =>
      'Начална стойност; автоматиката я уточнява по контура.';

  @override
  String get wallExteriorUnresolved =>
      'Някои стени изискват уточняване на предназначението или страната.';

  @override
  String get wallExteriorReview => 'Уточни';

  @override
  String get architectPickTitle => 'Избор на елемент';

  @override
  String get architectPickPrevious => 'Предишен елемент';

  @override
  String get architectPickNext => 'Следващ елемент';

  @override
  String get architectPickAdd => 'Добави към избраните';

  @override
  String get architectPickRemove => 'Махни от избраните';

  @override
  String architectPickNamed(String type, String name) {
    return '$type · $name';
  }

  @override
  String architectPickItem(String label, int index) {
    return '$label · $index';
  }

  @override
  String architectPickPosition(String label, int index, int count) {
    return '$label · $index/$count';
  }

  @override
  String get architectTouchSelectionHelp =>
      'Тап за избор; стрелки при застъпване. Задръж за меню.';

  @override
  String get architectSelectAll => 'По тип';

  @override
  String get propertiesBasic => 'Основни';

  @override
  String get propertiesMore => 'Още';

  @override
  String get propertiesExpand => 'Разгъни';

  @override
  String get propertiesCollapse => 'Свий';

  @override
  String get propertiesUnsaved => 'Незаписани промени';

  @override
  String get propertiesUnsavedHelp =>
      'Запазете промените или ги отхвърлете преди затваряне.';

  @override
  String get propertiesStay => 'Остани';

  @override
  String get propertiesDiscard => 'Отхвърли';

  @override
  String get propertiesInvalid => 'Проверете отбелязаните полета.';

  @override
  String get propertiesStale =>
      'Документът е променен. Отворете свойствата отново за актуалната версия.';

  @override
  String get propertiesAutomaticValue => 'Автоматично';

  @override
  String get propertiesCalculated => 'Изчислено';

  @override
  String propertiesSelection(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get propertiesGeometry => 'Геометрия';

  @override
  String get propertiesAppearance => 'Представяне';

  @override
  String get propertiesManual => 'Ръчно';

  @override
  String get propertiesClear => 'Изчисти стойността';

  @override
  String get propertiesDone => 'Готово';

  @override
  String get propertiesSource => 'Източник';

  @override
  String get propertiesScopeSelected => 'Избраните елементи';

  @override
  String get propertiesRadius => 'Радиус';

  @override
  String get propertiesTextHeight => 'Височина на текста';

  @override
  String get propertiesSaveOpen => 'Запази и отвори';

  @override
  String get propertiesSlope => 'Наклон';

  @override
  String get propertiesBaseOffset => 'Основа';

  @override
  String get propertiesMixedCompositionHelp =>
      'Изберете тип за замяна на избраните състави.';

  @override
  String get propertiesDiameter => 'Диаметър';

  @override
  String get commandIconAdd => 'Добавяне';

  @override
  String get commandIconRemove => 'Премахване';

  @override
  String get commandIconClose => 'Затваряне';

  @override
  String get commandIconConfirm => 'Потвърждаване';

  @override
  String get commandIconAddBox => 'Добавяне към избраното';

  @override
  String get commandIconAddCircle => 'Добавяне на елемент';

  @override
  String get commandIconRemoveCircle => 'Премахване на елемент';

  @override
  String get commandIconCheckBox => 'Избрано';

  @override
  String get commandIconCheckBoxEmpty => 'Неизбрано';

  @override
  String get commandIconRemoveBox => 'Изваждане от избраното';

  @override
  String get commandIconCheckCircle => 'Завършено';

  @override
  String get commandIconRadioOn => 'Активна опция';

  @override
  String get commandIconRadioOff => 'Неактивна опция';

  @override
  String get commandIconBack => 'Назад';

  @override
  String get commandIconForward => 'Напред';

  @override
  String get commandIconUp => 'Нагоре';

  @override
  String get commandIconDown => 'Надолу';

  @override
  String get commandIconChevronLeft => 'Предишно';

  @override
  String get commandIconChevronRight => 'Следващо';

  @override
  String get commandIconExpandLess => 'Свиване';

  @override
  String get commandIconExpandMore => 'Разгъване';

  @override
  String get commandIconFirstPage => 'Първа страница';

  @override
  String get commandIconLastPage => 'Последна страница';

  @override
  String get commandIconOutward => 'Отваряне навън';

  @override
  String get commandIconDiagonalDown => 'Преместване по диагонал';

  @override
  String get commandIconMoreHorizontal => 'Още команди';

  @override
  String get commandIconMoreVertical => 'Още опции';

  @override
  String get commandIconSearch => 'Търсене';

  @override
  String get commandIconSearchOff => 'Изчистване на търсенето';

  @override
  String get commandIconZoomIn => 'Увеличаване';

  @override
  String get commandIconZoomOut => 'Намаляване';

  @override
  String get commandIconRefresh => 'Опресняване';

  @override
  String get commandIconSync => 'Синхронизиране';

  @override
  String get commandIconSyncProblem => 'Проблем при синхронизиране';

  @override
  String get commandIconUndo => 'Отмяна';

  @override
  String get commandIconRedo => 'Възстановяване';

  @override
  String get commandIconHistory => 'История';

  @override
  String get commandIconSettings => 'Настройки';

  @override
  String get commandIconProperties => 'Свойства';

  @override
  String get commandIconInfo => 'Информация';

  @override
  String get commandIconHelp => 'Помощ';

  @override
  String get commandIconWarning => 'Предупреждение';

  @override
  String get commandIconError => 'Грешка';

  @override
  String get commandIconFilter => 'Филтриране';

  @override
  String get commandIconFilterOff => 'Изчистване на филтъра';

  @override
  String get commandIconFilterList => 'Филтриране на списъка';

  @override
  String get commandIconSort => 'Сортиране';

  @override
  String get commandIconDrag => 'Пренареждане';

  @override
  String get commandIconClearAll => 'Изчистване на всички';

  @override
  String get commandIconBackspace => 'Изтриване';

  @override
  String get commandIconSelect => 'Избиране';

  @override
  String get commandIconSelectAll => 'Избиране на всички';

  @override
  String get commandIconDeselect => 'Премахване на избора';

  @override
  String get commandIconMultiSelect => 'Множествен избор';

  @override
  String get commandIconPan => 'Панорамиране';

  @override
  String get commandIconMove => 'Преместване';

  @override
  String get commandIconMoveTransverse => 'Напречно преместване';

  @override
  String get commandIconDuplicate => 'Дублиране';

  @override
  String get commandIconEdit => 'Редактиране';

  @override
  String get commandIconRename => 'Преименуване';

  @override
  String get commandIconDelete => 'Изтриване';

  @override
  String get commandIconDeleteAll => 'Изтриване на всички';

  @override
  String get commandIconRotate => 'Завъртане';

  @override
  String get commandIconRotateLeft => 'Завъртане наляво';

  @override
  String get commandIconMirrorMove => 'Огледално преместване';

  @override
  String get commandIconMirrorCopy => 'Огледално копиране';

  @override
  String get commandIconFlipHorizontal => 'Хоризонтално обръщане';

  @override
  String get commandIconFlipVertical => 'Вертикално обръщане';

  @override
  String get commandIconSwapHorizontal => 'Хоризонтална размяна';

  @override
  String get commandIconSwapVertical => 'Вертикална размяна';

  @override
  String get commandIconSplit => 'Разделяне на елемент';

  @override
  String get commandIconCut => 'Изрязване';

  @override
  String get commandIconCutOpening => 'Изрязване на отвор';

  @override
  String get commandIconOffset => 'Отместване';

  @override
  String get commandIconNewPoint => 'Нова точка';

  @override
  String get commandIconJoin => 'Свързване на елементи';

  @override
  String get commandIconStraighten => 'Изправяне';

  @override
  String get commandIconGroup => 'Групиране';

  @override
  String get commandIconUngroup => 'Разгрупиране';

  @override
  String get commandIconEditGroup => 'Редактиране на група';

  @override
  String get commandIconFile => 'Файл';

  @override
  String get commandIconOpenFile => 'Отваряне на файл';

  @override
  String get commandIconFolder => 'Папка';

  @override
  String get commandIconOpenFolder => 'Отваряне на папка';

  @override
  String get commandIconNewFolder => 'Нова папка';

  @override
  String get commandIconCopyFolder => 'Копиране на папка';

  @override
  String get commandIconFolderOff => 'Недостъпна папка';

  @override
  String get commandIconFolderFavorite => 'Любима папка';

  @override
  String get commandIconArchive => 'Архив';

  @override
  String get commandIconSave => 'Запазване';

  @override
  String get commandIconSaveAs => 'Запазване като';

  @override
  String get commandIconDownload => 'Изтегляне';

  @override
  String get commandIconUpload => 'Качване';

  @override
  String get commandIconPrint => 'Печат';

  @override
  String get commandIconShare => 'Споделяне';

  @override
  String get commandIconLink => 'Връзка';

  @override
  String get commandIconUnlink => 'Премахване на връзка';

  @override
  String get commandIconExternal => 'Отваряне в нов прозорец';

  @override
  String get commandIconThemeDark => 'Тъмна тема';

  @override
  String get commandIconThemeLight => 'Светла тема';

  @override
  String get commandIconThemeAuto => 'Автоматична тема';

  @override
  String get commandIconLanguage => 'Език';

  @override
  String get commandIconUpdate => 'Проверка за обновяване';

  @override
  String get commandIconBug => 'Диагностика';

  @override
  String get commandIconHome => 'Начало';

  @override
  String get commandIconFavorite => 'Любими';

  @override
  String get commandIconStar => 'Отбелязано';

  @override
  String get commandIconBookmark => 'Отметка';

  @override
  String get commandIconBookmarkAdd => 'Добавяне на отметка';

  @override
  String get commandIconBookmarks => 'Отметки';

  @override
  String get commandIconEmail => 'Електронна поща';

  @override
  String get commandIconWifi => 'Локална мрежа';

  @override
  String get commandIconWifiOff => 'Мрежата е недостъпна';

  @override
  String get commandIconComputer => 'Компютър';

  @override
  String get commandIconStorage => 'Хранилище';

  @override
  String get commandIconPayment => 'Плащане';

  @override
  String get commandIconSecurity => 'Сигурност';

  @override
  String get commandIconVerified => 'Проверено';

  @override
  String get commandIconLock => 'Заключване';

  @override
  String get commandIconUnlock => 'Отключване';

  @override
  String get commandIconWall => 'Стена';

  @override
  String get commandIconDoor => 'Врата';

  @override
  String get commandIconWindow => 'Прозорец';

  @override
  String get commandIconColumn => 'Колона';

  @override
  String get commandIconBeam => 'Греда';

  @override
  String get commandIconSlab => 'Плоча';

  @override
  String get commandIconOpening => 'Отвор';

  @override
  String get commandIconRoof => 'Покрив';

  @override
  String get commandIconStairs => 'Стълба';

  @override
  String get commandIconAxis => 'Конструктивна ос';

  @override
  String get commandIconSection => 'Разрез';

  @override
  String get commandIconElevation => 'Фасада';

  @override
  String get commandIconBuilding => 'Сграда';

  @override
  String get commandIconNewBuilding => 'Нова сграда';

  @override
  String get commandIconBuildingOff => 'Скриване на сградата';

  @override
  String get commandIconStoreys => 'Етажи';

  @override
  String get commandIconZone => 'Зона';

  @override
  String get commandIconSchedule => 'Спецификация';

  @override
  String get commandIconZoneSchedule => 'Таблица на зоните';

  @override
  String get commandIconDimension => 'Кота за размер';

  @override
  String get commandIconLevel => 'Кота за височина';

  @override
  String get commandIconMeasure => 'Измерване на разстояние';

  @override
  String get commandIconMeasureArea => 'Измерване на площ';

  @override
  String get commandIconMeasureAngle => 'Измерване на ъгъл';

  @override
  String get commandIconMeasureRadius => 'Измерване на радиус';

  @override
  String get commandIconLine => 'Линия';

  @override
  String get commandIconPolyline => 'Полилиния';

  @override
  String get commandIconRectangle => 'Правоъгълник';

  @override
  String get commandIconHatch => 'Щриховка';

  @override
  String get commandIconText => 'Текст';

  @override
  String get commandIconTextSize => 'Размер на текста';

  @override
  String get commandIconTextIncrease => 'По-голям текст';

  @override
  String get commandIconTextDecrease => 'По-малък текст';

  @override
  String get commandIconAlignLeft => 'Подравняване вляво';

  @override
  String get commandIconAlignCenter => 'Центриране';

  @override
  String get commandIconAlignTop => 'Подравняване горе';

  @override
  String get commandIconAlignBottom => 'Подравняване долу';

  @override
  String get commandIconLayers => 'Слоеве';

  @override
  String get commandIconGhostStoreys => 'Съседни етажи';

  @override
  String get commandIconSheets => 'Листове';

  @override
  String get commandIconLayersOff => 'Скриване на слоевете';

  @override
  String get commandIconGrid => 'Мрежа';

  @override
  String get commandIconGridOff => 'Скриване на мрежата';

  @override
  String get commandIconTerrain => 'Терен';

  @override
  String get commandIconFloorDrain => 'Подов сифон';

  @override
  String get commandIconWater => 'Вода';

  @override
  String get commandIconFoundation => 'Фундамент';

  @override
  String get commandIconWallJoint => 'Съединение на стени';

  @override
  String get commandIconRoundedCorner => 'Заобляне на ъгъл';

  @override
  String get commandIconLineStyle => 'Стил на линия';

  @override
  String get commandIconLineWeight => 'Дебелина на линия';

  @override
  String get commandIconPoints => 'Точки';

  @override
  String get commandIconMagnet => 'Прилепване';

  @override
  String get commandIconGesture => 'Свободно рисуване';

  @override
  String get commandIconComponent => 'Библиотека с компоненти';

  @override
  String get commandIconFurniture => 'Обзавеждане';

  @override
  String get commandIconBed => 'Спалня';

  @override
  String get commandIconBath => 'Баня';

  @override
  String get commandIconKitchen => 'Кухня';

  @override
  String get commandIconBalcony => 'Балкон';

  @override
  String get commandIconFence => 'Ограда';

  @override
  String get commandIconCabin => 'Дървена сграда';

  @override
  String get commandIconTree => 'Озеленяване';

  @override
  String get commandIconAnalysis => 'Анализ';

  @override
  String get commandIconSeismic => 'Сеизмичен анализ';

  @override
  String get commandIconBolt => 'Натоварване';

  @override
  String get commandIconEngineering => 'Инженерни инструменти';

  @override
  String get commandIconGraph => 'Връзки в модела';

  @override
  String get commandIconChart => 'Диаграма';

  @override
  String get commandIconView3D => 'Тримерен изглед';

  @override
  String get commandIconOrbit => 'Обикаляне';

  @override
  String get commandIconFly => 'Свободно движение в 3D';

  @override
  String get commandIconViewTop => 'Изглед отгоре';

  @override
  String get commandIconViewFront => 'Изглед отпред';

  @override
  String get commandIconViewRight => 'Изглед отдясно';

  @override
  String get commandIconViewBottom => 'Изглед отдолу';

  @override
  String get commandIconViewBack => 'Изглед отзад';

  @override
  String get commandIconVisible => 'Показване';

  @override
  String get commandIconHidden => 'Скриване';

  @override
  String get commandIconFitView => 'Побиране в изгледа';

  @override
  String get commandIconFullscreen => 'Цял екран';

  @override
  String get commandIconExitFullscreen => 'Изход от цял екран';

  @override
  String get commandIconAspectRatio => 'Съотношение на страните';

  @override
  String get commandIconPortrait => 'Вертикална ориентация';

  @override
  String get commandIconScreenRotate => 'Завъртане на екрана';

  @override
  String get commandIconScreenLock => 'Заключване на ориентацията';

  @override
  String get commandIconCompare => 'Сравняване';

  @override
  String get commandIconCrop => 'Изрязване на рамка';

  @override
  String get commandIconOpacity => 'Прозрачност';

  @override
  String get commandIconImage => 'Изображение';

  @override
  String get commandIconImageAdd => 'Добавяне на изображение';

  @override
  String get commandIconImageFilter => 'Ефекти на изображението';

  @override
  String get commandIconImageBroken => 'Недостъпно изображение';

  @override
  String get commandIconCamera => 'Камера';

  @override
  String get commandIconPalette => 'Цветове';

  @override
  String get commandIconFill => 'Запълване';

  @override
  String get commandIconBrush => 'Четка';

  @override
  String get commandIconPixelated => 'Пикселно показване';

  @override
  String get commandIconSmooth => 'Гладко показване';

  @override
  String get commandIconBook => 'Четене';

  @override
  String get commandIconLibrary => 'Библиотека';

  @override
  String get commandIconBookClosed => 'Книга';

  @override
  String get commandIconNotes => 'Бележки';

  @override
  String get commandIconComment => 'Коментар';

  @override
  String get commandIconList => 'Списък';

  @override
  String get commandIconNumberedList => 'Номериран списък';

  @override
  String get commandIconChecklist => 'Контролен списък';

  @override
  String get commandIconWrapText => 'Пренасяне на текст';

  @override
  String get commandIconLineSpacing => 'Междуредие';

  @override
  String get commandIconTable => 'Таблица';

  @override
  String get commandIconPdf => 'PDF документ';

  @override
  String get commandIconCode => 'Код';

  @override
  String get commandIconCodeOff => 'Скриване на кода';

  @override
  String get commandIconFunctions => 'Формула';

  @override
  String get commandIconWatermark => 'Воден знак';

  @override
  String get commandIconLayoutGrid => 'Мрежово оформление';

  @override
  String get commandIconLayoutRows => 'Редово оформление';

  @override
  String get commandIconLayoutSidebar => 'Страничен панел';

  @override
  String get commandIconLayoutCarousel => 'Каруселен изглед';

  @override
  String get commandIconLayoutCustom => 'Настройване на оформлението';

  @override
  String get commandIconPlay => 'Пускане';

  @override
  String get commandIconPlayCircle => 'Начало на възпроизвеждането';

  @override
  String get commandIconPause => 'Пауза';

  @override
  String get commandIconPauseCircle => 'Пауза на възпроизвеждането';

  @override
  String get commandIconStop => 'Спиране';

  @override
  String get commandIconStopCircle => 'Спиране на възпроизвеждането';

  @override
  String get commandIconNextTrack => 'Следващ запис';

  @override
  String get commandIconPreviousTrack => 'Предишен запис';

  @override
  String get commandIconFastForward => 'Превъртане напред';

  @override
  String get commandIconFastRewind => 'Превъртане назад';

  @override
  String get commandIconForwardTen => 'Десет секунди напред';

  @override
  String get commandIconReplayTen => 'Десет секунди назад';

  @override
  String get commandIconRepeat => 'Повтаряне';

  @override
  String get commandIconRepeatOne => 'Повтаряне на текущото';

  @override
  String get commandIconVolume => 'Звук';

  @override
  String get commandIconMute => 'Заглушаване';

  @override
  String get commandIconVideo => 'Видео';

  @override
  String get commandIconPresentation => 'Презентация';

  @override
  String get commandIconAnimation => 'Анимация';

  @override
  String get commandIconMap => 'Карта';

  @override
  String get commandIconLocation => 'Местоположение';

  @override
  String get commandIconLocationAdd => 'Добавяне на местоположение';

  @override
  String get commandIconLocationEdit => 'Редактиране на местоположение';

  @override
  String get commandIconLocate => 'Намиране на местоположението';

  @override
  String get commandIconCompass => 'Компас';

  @override
  String get commandIconGlobe => 'Координатна система';

  @override
  String get commandIconRoute => 'Маршрут';

  @override
  String get commandIconAlternativeRoute => 'Алтернативен маршрут';

  @override
  String get commandIconTurnLeft => 'Завой наляво';

  @override
  String get commandIconTurnRight => 'Завой надясно';

  @override
  String get commandIconFlag => 'Маркер по маршрута';

  @override
  String get commandIconFinish => 'Финал';

  @override
  String get commandIconWalk => 'Ходене';

  @override
  String get commandIconBicycle => 'Велосипед';

  @override
  String get commandIconTag => 'Етикет';

  @override
  String get commandIconPin => 'Закачване';

  @override
  String get commandIconCalendar => 'Дата';

  @override
  String get commandIconMedical => 'Медицински инструменти';

  @override
  String get commandIconFingerprint => 'Подпис';

  @override
  String get commandIconAuto => 'Автоматично';

  @override
  String get commandIconScience => 'Експериментални инструменти';

  @override
  String get commandIconRocket => 'Стартиране';

  @override
  String get commandIconInventory => 'Пресети';

  @override
  String get commandIconBalance => 'Конструктивни проверки';

  @override
  String get commandIconWeb => 'Уеб страница';

  @override
  String get commandIconSpace => 'Интервал';

  @override
  String get commandIconRoadEdit => 'Редактиране на маршрут';

  @override
  String get commandIconLightbulb => 'Съвети';

  @override
  String get commandIconGalleryTitle => 'Икони на командите';

  @override
  String get commandIconGallerySearch => 'Търсене на команди';

  @override
  String get commandIconGalleryLight => 'Светло';

  @override
  String get commandIconGalleryDark => 'Тъмно';

  @override
  String get commandIconAlignRight => 'Подравняване вдясно';

  @override
  String get commandIconPolygon => 'Полигон';

  @override
  String get commandIconArc => 'Дъга';

  @override
  String get commandIconRoofGable => 'Двускатен покрив';

  @override
  String get commandIconRoofHip => 'Четирискатен покрив';

  @override
  String get commandIconRoofShed => 'Едноскатен покрив';

  @override
  String get commandIconRoofFlat => 'Плосък покрив';

  @override
  String get commandIconRoofMansard => 'Мансарден покрив';

  @override
  String get commandIconSelectionContained => 'Избиране изцяло вътре';

  @override
  String get commandIconSelectionCrossing => 'Избиране при пресичане';

  @override
  String get commandIconShadingEdges => 'Сенки с ръбове';

  @override
  String get commandIconShadingSmooth => 'Гладки сенки';

  @override
  String get commandIconShadingFlat => 'Плоски сенки';

  @override
  String get commandIconShadingWire => 'Телена мрежа';

  @override
  String get commandIconShadingXray => 'Прозрачен модел';

  @override
  String get commandIconMask => 'Маска (Маскиращ контур)';

  @override
  String get commandIconMultileader => 'Показалец със стрелка';

  @override
  String get commandIconSpline => 'Сплайн';

  @override
  String get commandIconEllipse => 'Елипса';

  @override
  String get commandIconRoofSlope => 'Наклон на покрив';

  @override
  String get commandIconLineArrow => 'Линия със стрелка';

  @override
  String get commandIconLineDot => 'Линия с точка';

  @override
  String get commandIconDecorative3D => '3D Декорации';

  @override
  String get commandUiCopyThisError => 'Копиране на грешката';

  @override
  String get commandUiErrorCopiedToClipboard => 'Грешката е копирана';

  @override
  String get commandUiCopied => 'Копирано!';

  @override
  String get commandUiCopyAllLogs => 'Копиране на всички записи';

  @override
  String get commandUiGoToHome => 'Към началото';

  @override
  String get commandUiCopyReport => 'Копиране на отчета';

  @override
  String get commandUiViewErrorLog => 'Дневник на грешките';

  @override
  String get commandUiHideTechnicalDetails =>
      'Скриване на техническите подробности';

  @override
  String get commandUiShowTechnicalDetails =>
      'Показване на техническите подробности';

  @override
  String get commandUiSearchByCountryProjectionOrEpsgCode =>
      'Търсене по държава, проекция или EPSG код…';

  @override
  String get commandUiSaveSelection => 'Запазване на избора';

  @override
  String get commandUiHex => 'HEX';

  @override
  String get commandUiJsonBimJson => 'JSON (.bim.json)';

  @override
  String get commandUiCanvasBackground => 'Фон на платното';

  @override
  String get commandUiFlipOrientation => 'Обръщане';

  @override
  String get commandUiFlipHorizontal => 'Хоризонтално обръщане';

  @override
  String get commandUiFlipVertical => 'Вертикално обръщане';

  @override
  String get commandUiShareExport => 'Споделяне и експорт';

  @override
  String get commandUiShareOriginalCdr => 'Споделяне на оригиналния .CDR';

  @override
  String get commandUiExportAsPngImage => 'Експорт като PNG';

  @override
  String get commandUiPrintExportPdf => 'Печат / експорт в PDF';

  @override
  String get commandUiTryAgain => 'Нов опит';

  @override
  String get commandUiSearch => 'Търсене…';

  @override
  String get commandUiViewAsPlainText => 'Преглед като обикновен текст';

  @override
  String get commandUiContinueAnyway => 'Продължаване';

  @override
  String get commandUiCloseSearch => 'Затваряне на търсенето';

  @override
  String get commandUiDisableWordWrap => 'Без пренасяне на текст';

  @override
  String get commandUiEnableWordWrap => 'Пренасяне на текст';

  @override
  String get commandUiCopyAll => 'Копиране на всичко';

  @override
  String get commandUiShowRaw => 'Изходен текст';

  @override
  String get commandUiPrettyPrint => 'Форматиране';

  @override
  String get commandUiShowSecrets => 'Показване на поверителните стойности';

  @override
  String get commandUiHideSecrets => 'Скриване на поверителните стойности';

  @override
  String get commandUiEnableSyntaxHighlighting => 'Синтактично оцветяване';

  @override
  String commandUiFontSizeValue(String value1) {
    return 'Размер на шрифта ($value1)';
  }

  @override
  String commandUiFontSizeValue2(String value1) {
    return 'Размер на шрифта: $value1';
  }

  @override
  String get commandUiReadingMode => 'Режим на четене';

  @override
  String commandUiValueTapToChange(String value1) {
    return '$value1 (докоснете за промяна)';
  }

  @override
  String get commandUiRemoveBookmark => 'Премахване на отметката';

  @override
  String get commandUiAddBookmark => 'Добавяне на отметка';

  @override
  String get commandUiSavedBookmarks => 'Запазени отметки';

  @override
  String get commandUiComicInfo => 'Данни за комикса';

  @override
  String commandUiPageValueError(String value1) {
    return 'Грешка на страница $value1';
  }

  @override
  String get commandUiDecrease => 'Намаляване';

  @override
  String get commandUiIncrease => 'Увеличаване';

  @override
  String get commandUiRestartFromPage1UponReachingTheEnd =>
      'Повтаряне от първата страница след края';

  @override
  String
  get commandUiAutomaticallySuspendPageTurnsWhileInspectingPanelsZoomedIn =>
      'Спиране на прелистването при разглеждане с увеличение';

  @override
  String commandUiErrorLoadingPageValue(String value1) {
    return 'Грешка при зареждане на страница $value1';
  }

  @override
  String get commandUiToggleRawText => 'Изходен текст';

  @override
  String get commandUiDelimiter => 'Разделител';

  @override
  String get commandUiComma => 'Запетая (,)';

  @override
  String get commandUiSemicolon => 'Точка и запетая (;)';

  @override
  String get commandUiTabT => 'Табулация (\\\\t)';

  @override
  String get commandUiPipe => 'Вертикална черта (|)';

  @override
  String get commandUiSearchRows => 'Търсене в редовете…';

  @override
  String get commandUiEmptyCsv => 'Празен CSV';

  @override
  String get commandUiNoMatches => 'Няма съвпадения';

  @override
  String get commandUiShowingFirst1000RowsForPerformance =>
      'Показват се първите 1000 реда за по-бърза работа';

  @override
  String get commandUiToggleHudText => 'Показване на надписите';

  @override
  String get commandUiShowMetadata => 'Метаданни';

  @override
  String get commandUiPanZoom => 'Панорамиране и мащабиране';

  @override
  String get commandUiWindowLevelDragDragOnScreen =>
      'Прозорец / ниво (плъзгане по екрана)';

  @override
  String get commandUiRulerMeasurementMm => 'Измерване с линия (mm)';

  @override
  String commandUiClearValue(String value1) {
    return 'Изчистване ($value1)';
  }

  @override
  String get commandUiSelectSeries => 'Избор на серия';

  @override
  String get commandUiRulerMeasurement => 'Измерване с линия';

  @override
  String get commandUiPauseCine => 'Пауза на серията';

  @override
  String get commandUiPlayCine => 'Възпроизвеждане на серията';

  @override
  String get commandUiReset => 'Нулиране';

  @override
  String get commandUiSearchInDocument => 'Търсене в документа';

  @override
  String get commandUiCopyDocumentText => 'Копиране на текста';

  @override
  String get commandUiDocumentProperties => 'Свойства на документа';

  @override
  String get commandUiSearchInDocument2 => 'Търсене в документа…';

  @override
  String get commandUiMinimizeControls => 'Свиване на контролите';

  @override
  String get commandUiExitFullscreenEsc => 'Изход от цял екран (ESC)';

  @override
  String commandUiElevationValueValueElements(String value1, String value2) {
    return 'Кота: $value1 • $value2 елемента';
  }

  @override
  String get commandUiIsolateStorey => 'Изолиране на етажа';

  @override
  String commandUiValueItems(String value1) {
    return '$value1 записа';
  }

  @override
  String get commandUiIsolateCategory => 'Изолиране на категорията';

  @override
  String commandUiValueElements(String value1) {
    return '$value1 елемента';
  }

  @override
  String get commandUiIsolateLayer => 'Изолиране на слоя';

  @override
  String get commandUiApplyClose => 'Прилагане и затваряне';

  @override
  String get commandUiFitToScreen => 'Побиране на екрана';

  @override
  String get commandUiImport => 'Импорт';

  @override
  String get commandUiExitMeasureMarkup => 'Изход от измерване и бележки';

  @override
  String get commandUiMeasureTools => 'Измерване';

  @override
  String get commandUiSaveMergedDxf => 'Запазване на обединения DXF';

  @override
  String get commandUiSaveAnnotatedDxf => 'Запазване на DXF с бележки';

  @override
  String get commandUiCanvasTheme => 'Тема на платното';

  @override
  String get commandUiExportAsFastKcad => 'Експорт като бърз KCAD';

  @override
  String get commandUiHideCadGrid => 'Скриване на CAD мрежата';

  @override
  String get commandUiShowCadGrid => 'Показване на CAD мрежата';

  @override
  String get commandUiDrawingProperties => 'Свойства на чертежа';

  @override
  String get commandUiShareFile => 'Споделяне на файла';

  @override
  String get commandUiPrintExport => 'Печат / експорт';

  @override
  String get commandUiEnterAnnotationTextOrSelectAPresetBelow =>
      'Въведете бележка или изберете готов текст…';

  @override
  String get commandUiDeleteNote => 'Изтриване на бележката';

  @override
  String get commandUiUpdateNote => 'Обновяване на бележката';

  @override
  String get commandUiAddNote => 'Добавяне на бележка';

  @override
  String commandUiSnapValue(String value1) {
    return 'Прилепване: $value1';
  }

  @override
  String get commandUiClearMeasurement => 'Изчистване на измерването';

  @override
  String get commandUiExitMeasurement => 'Изход от измерване';

  @override
  String get commandUiTight => 'Сбито';

  @override
  String get commandUiRelaxed => 'Свободно';

  @override
  String get commandUiPages => 'Страници';

  @override
  String get commandUiScroll => 'Превъртане';

  @override
  String get commandUiSearchBook => 'Търсене в книгата';

  @override
  String get commandUiPageFlipModeTapForContinuous =>
      'Страници (докоснете за непрекъснат преглед)';

  @override
  String get commandUiContinuousScrollTapForPages =>
      'Непрекъснат преглед (докоснете за страници)';

  @override
  String get commandUiReadingSettings => 'Настройки за четене';

  @override
  String get commandUiBookInfo => 'Данни за книгата';

  @override
  String get commandUiSearchInBookText => 'Търсене в текста на книгата…';

  @override
  String get commandUiOpeningEBook => 'Отваряне на електронната книга…';

  @override
  String get commandUiNoContentFound => 'Няма съдържание';

  @override
  String get commandUiPrevChapter => 'Предишна глава';

  @override
  String get commandUiNextChapter => 'Следваща глава';

  @override
  String commandUiChapterValue(String value1) {
    return 'Глава $value1';
  }

  @override
  String get commandUiPrev => 'Предишна';

  @override
  String get commandUiRotate90Clockwise => 'Завъртане с 90° надясно';

  @override
  String get commandUiFitToViewCenter => 'Побиране и центриране';

  @override
  String get commandUiTypeHereToPreview => 'Въведете текст за преглед';

  @override
  String get commandUiFolderName => 'Име на папката';

  @override
  String get commandUiEnterFolderDisplayName => 'Име за показване на папката';

  @override
  String get commandUiEnterAmountInMax20 => 'Сума в € (до 20 €)';

  @override
  String get commandUiEG10 => 'напр. 10';

  @override
  String get commandUiRevolut => 'Revolut';

  @override
  String get commandUiPaypal => 'PayPal';

  @override
  String get commandUiFilterByCategory => 'Филтриране по категория';

  @override
  String get commandUiIncludeSubfoldersOn => 'С подпапки';

  @override
  String get commandUiIncludeSubfoldersOff => 'Без подпапки';

  @override
  String get commandUiRenameFolder => 'Преименуване на папката';

  @override
  String get commandUiRemoveFolderFromList => 'Премахване от списъка';

  @override
  String get commandUiSelectFolder => 'Избор на папка';

  @override
  String get commandUiFileNoLongerExistsOnTheDevice =>
      'Файлът вече не съществува на устройството.';

  @override
  String get commandUiLicenses => 'Лицензи';

  @override
  String get commandUiLogs => 'Дневник';

  @override
  String get commandUiCopyUrl => 'Копиране на адреса';

  @override
  String get commandUiCloseServer => 'Затваряне на сървъра';

  @override
  String get commandUiStopSharing => 'Спиране на споделянето';

  @override
  String get commandUiAllOptions => 'Всички опции';

  @override
  String get commandUiPlotterProperties => 'Свойства на плотерния файл';

  @override
  String get commandUiBackgroundCheckerboard => 'Фон: шахматен';

  @override
  String get commandUiBackgroundDark => 'Фон: тъмен';

  @override
  String get commandUiBackgroundLight => 'Фон: светъл';

  @override
  String get commandUiRenderingCrispPixelPerfect =>
      'Показване: точно по пиксели';

  @override
  String get commandUiRenderingSmooth => 'Показване: гладко';

  @override
  String get commandUiSingleImageView => 'Едно изображение';

  @override
  String get commandUiAllResolutionsGrid => 'Всички резолюции';

  @override
  String commandUiShareSizeValueValuePng(String value1, String value2) {
    return 'Споделяне на размера ($value1×$value2 PNG)';
  }

  @override
  String get commandUiShareOriginalIcoFile => 'Споделяне на оригиналния .ico';

  @override
  String get commandUiPrintSaveAsPdf => 'Печат / запазване като PDF';

  @override
  String get commandUiFlipImage => 'Обръщане на изображението';

  @override
  String get commandUiMoreActions => 'Още действия';

  @override
  String get commandUiPrintSavePdf => 'Печат / запазване в PDF';

  @override
  String get commandUiResetViewTransforms =>
      'Нулиране на изгледа и трансформациите';

  @override
  String commandUiFailedToRenderImageValue(String value1) {
    return 'Грешка при показване на изображението: $value1';
  }

  @override
  String get commandUiBackToProject => 'Към проекта';

  @override
  String get commandUiResetZoom11 => 'Мащаб 1:1';

  @override
  String get commandUiFormattedView => 'Форматиран преглед';

  @override
  String get commandUiRawMarkdownSource => 'Изходен Markdown';

  @override
  String get commandUiCopyMarkdown => 'Копиране на Markdown';

  @override
  String get commandUiMarkdownProperties => 'Свойства на Markdown';

  @override
  String commandUiPcbLayersValueValue(String value1, String value2) {
    return 'PCB слоеве ($value1/$value2)';
  }

  @override
  String get commandUi1MmMeasurementGrid => 'Измервателна мрежа 1 mm';

  @override
  String get commandUiTogglePadNumbers => 'Номера на контактните площадки';

  @override
  String get commandUiBoardArchiveProperties => 'Свойства на платката / архива';

  @override
  String get commandUiPcbCanvasTheme => 'Тема на PCB платното';

  @override
  String get commandUiViewArchiveFiles => 'Файлове в архива';

  @override
  String get commandUiTop => 'ГОРЕ';

  @override
  String get commandUiBottom => 'ДОЛУ';

  @override
  String get commandUiAll => 'ВСИЧКИ';

  @override
  String get commandUiFitBoardToViewCenter =>
      'Побиране и центриране на платката';

  @override
  String get commandUiInteractiveZoomViewer => 'Преглед с увеличение';

  @override
  String get commandUiSearchDesignatorValuePackageEGR110K =>
      'Търсене по означение, стойност или корпус (напр. R1, 10k)…';

  @override
  String commandUiPackageValuevalue(String value1, String value2) {
    return 'Корпус: $value1$value2';
  }

  @override
  String get commandUiOpenIn3DCadViewer => 'Отваряне в 3D CAD';

  @override
  String get commandUiOpenPdfSchematic => 'Отваряне на PDF схемата';

  @override
  String get commandUiViewKicadSchematic => 'Преглед на KiCad схемата';

  @override
  String get commandUiSearchFilesInArchive =>
      'Търсене във файловете на архива…';

  @override
  String commandUiAllValue(String value1) {
    return 'Всички ($value1)';
  }

  @override
  String get commandUiCouldNotLoadImage => 'Изображението не може да се зареди';

  @override
  String get commandUiCloseEsc => 'Затваряне (Esc)';

  @override
  String get commandUiResetZoom100 => 'Мащаб 100%';

  @override
  String get commandUiPreviousImageLeftArrow =>
      'Предишно изображение (стрелка наляво)';

  @override
  String get commandUiNextImageRightArrow =>
      'Следващо изображение (стрелка надясно)';

  @override
  String get commandUiZoomIn => 'Увеличаване (+)';

  @override
  String get commandUiZoomOut => 'Намаляване (-)';

  @override
  String get commandUiFitToView => 'Побиране в изгледа';

  @override
  String get commandUiExitReadingModeBackToOriginalPdf =>
      'Изход от четене (към оригиналния PDF)';

  @override
  String get commandUiReadingModeReflowEBook =>
      'Режим на четене (преформатиране / книга)';

  @override
  String get commandUiToggleInvertColors => 'Обръщане на цветовете';

  @override
  String get commandUiPdfProperties => 'Свойства на PDF';

  @override
  String get commandUiSharePdf => 'Споделяне на PDF';

  @override
  String get commandUiPrintPdf => 'Печат на PDF';

  @override
  String get commandUiFitPageToScreen => 'Побиране на страницата';

  @override
  String get commandUiEnterPfxPassword => 'Парола за PFX';

  @override
  String get commandUiOriginalPdf => 'Оригинален PDF';

  @override
  String get commandUiDecreaseFontSize => 'Намаляване на шрифта';

  @override
  String get commandUiIncreaseFontSize => 'Увеличаване на шрифта';

  @override
  String get commandUiSwipePages => 'Прелистване';

  @override
  String get commandUiViewOriginalPdfPage => 'Оригинална PDF страница';

  @override
  String get commandUiGroupByCategory => 'Групиране по категории';

  @override
  String get commandUiSearchFilesInProject =>
      'Търсене във файловете на проекта…';

  @override
  String get commandUiByCategory => 'По категории';

  @override
  String get commandUiMoveUp => 'Преместване нагоре';

  @override
  String get commandUiMoveDown => 'Преместване надолу';

  @override
  String get commandUiExitPresentation => 'Изход от презентацията';

  @override
  String get commandUiRouteDetails => 'Данни за маршрута';

  @override
  String get commandUiShareRoute => 'Споделяне на маршрута';

  @override
  String get commandUiMapOverlays => 'Слоеве на картата';

  @override
  String get commandUiFitRoute => 'Побиране на маршрута';

  @override
  String get commandUiCenterOnLocation => 'Центриране по местоположение';

  @override
  String get commandUiShowMyLocation => 'Моето местоположение';

  @override
  String get commandUiCalibrateCompass => 'Калибриране на компаса';

  @override
  String get commandUiHikingTrailsMarkings => 'Пешеходни маршрути и маркировки';

  @override
  String get commandUiWaymarkedTrailsOfficialMountainRouteColorsCodesFromOsm =>
      'Waymarked Trails: официални цветове и кодове на планинските маршрути от OSM';

  @override
  String get commandUiMtbCyclingRoutes => 'Планински и велосипедни маршрути';

  @override
  String get commandUiWaymarkedTrailsDedicatedMountainBikeAndCyclingNetwork =>
      'Waymarked Trails: мрежа за планинско и шосейно колоездене';

  @override
  String get commandUiAutocadDxfSColSWallSBeamSSlabSAxis =>
      'AutoCAD DXF (S-COL, S-WALL, S-BEAM, S-SLAB, S-AXIS)';

  @override
  String commandUiValueEntities(String value1) {
    return '$value1 обекта';
  }

  @override
  String get commandUiWhitePageOn => 'Бяла страница: включена';

  @override
  String get commandUiWhitePageOffTransparent =>
      'Бяла страница: изключена (прозрачен фон)';

  @override
  String get commandUiFindInText => 'Търсене в текста';

  @override
  String get commandUiExitReadingModeCodeLogView =>
      'Изход от четене (код / дневник)';

  @override
  String get commandUiReadingModeReflowOverflowEBook =>
      'Режим на четене (преформатиране / превъртане / книга)';

  @override
  String get commandUiSwitchToProportionalFont => 'Пропорционален шрифт';

  @override
  String get commandUiSwitchToMonospaceFont => 'Моноширинен шрифт';

  @override
  String get commandUiTextProperties => 'Свойства на текста';

  @override
  String get commandUiFindInText2 => 'Търсене в текста…';

  @override
  String get commandUiPreviousMatch => 'Предишно съвпадение';

  @override
  String get commandUiNextMatch => 'Следващо съвпадение';

  @override
  String get commandUiRawView => 'Изходен преглед';

  @override
  String get commandUiGoBack => 'Назад';

  @override
  String get commandUiLoopOn => 'Повтаряне: включено';

  @override
  String get commandUiLoopOff => 'Повтаряне: изключено';

  @override
  String get commandUiPlaybackSpeed => 'Скорост на възпроизвеждане';

  @override
  String get commandUiUnlockOrientation => 'Отключване на ориентацията';

  @override
  String get commandUiLockLandscape => 'Заключване хоризонтално';

  @override
  String get commandUiUnmute => 'Включване на звука';

  @override
  String commandUiWorkbookSheetsValue(String value1) {
    return 'Листове в книгата ($value1)';
  }

  @override
  String commandUiSheetValue(String value1) {
    return 'Лист $value1';
  }

  @override
  String get commandUiSearchInSheet => 'Търсене в листа';

  @override
  String get commandUiAllSheets => 'Всички листове';

  @override
  String get commandUiSpreadsheetProperties => 'Свойства на таблицата';

  @override
  String get commandUiSearchInActiveSheet => 'Търсене в активния лист…';

  @override
  String get commandUiCopyCellText => 'Копиране на текста на клетката';

  @override
  String get commandUiCellContentCopiedToClipboard =>
      'Съдържанието на клетката е копирано';

  @override
  String commandUiAllSheetsValue(String value1) {
    return 'Всички листове ($value1)';
  }

  @override
  String get commandOptionLightStudio => 'Светло студио';

  @override
  String get commandOptionDarkStudio => 'Тъмно студио';

  @override
  String get commandOptionPureWhite => 'Бяло';

  @override
  String get commandOptionPureBlack => 'Черно';

  @override
  String get commandOptionDarkCad => 'Тъмен CAD';

  @override
  String get commandOptionTransparencyGrid => 'Мрежа за прозрачност';

  @override
  String get commandOptionFr4Green => 'Зелен FR4';

  @override
  String get commandOptionMatteBlack => 'Матово черно';

  @override
  String get commandOptionArduinoBlue => 'Син Arduino';

  @override
  String get commandOptionSparkfunRed => 'Червен SparkFun';

  @override
  String get commandOptionHighContrast => 'Висок контраст';

  @override
  String get commandOptionPcbLayersGerber => 'PCB слоеве (Gerber)';

  @override
  String get commandOptionCncDrillHoles => 'Отвори за CNC пробиване';

  @override
  String get commandOption3DCadModels => '3D CAD модели';

  @override
  String get commandOptionSchematicsCircuits => 'Схеми и вериги';

  @override
  String get commandOptionImages3DRenders => 'Изображения и 3D визуализации';

  @override
  String get commandOptionBillOfMaterialsBom => 'Спецификация (BOM)';

  @override
  String get commandOptionAssemblyPlacementCpl => 'Монтаж и разположение (CPL)';

  @override
  String get commandOptionDocumentationDrawings => 'Документация и чертежи';

  @override
  String get commandOptionSourceCadProject => 'Изходен CAD проект';

  @override
  String get commandOptionReportsNotes => 'Отчети и бележки';

  @override
  String get commandOptionOtherFiles => 'Други файлове';

  @override
  String get commandOptionGerbers => 'Gerber';

  @override
  String get commandOptionPhotosRenders => 'Снимки и визуализации';

  @override
  String get commandOptionBomParts => 'Спецификация и детайли';

  @override
  String get commandOptionSchematics => 'Схеми';

  @override
  String get commandOptionDocsReports => 'Документи и отчети';

  @override
  String get commandOptionAllFiles => 'Всички файлове';

  @override
  String get commandOptionLeftToRightWestern => 'Отляво надясно';

  @override
  String get commandOptionRightToLeftManga => 'Отдясно наляво (манга)';

  @override
  String get commandOptionVerticalScrollWebtoon =>
      'Вертикално превъртане (Webtoon)';

  @override
  String get commandOptionLtr => 'Л→Д';

  @override
  String get commandOptionManga => 'Манга';

  @override
  String get commandOptionWebtoon => 'Webtoon';

  @override
  String get commandOptionLightPaper => 'Светла хартия';

  @override
  String get commandOptionWarmSepia => 'Топла сепия';

  @override
  String get commandOptionDarkCharcoal => 'Тъмносиво';

  @override
  String get commandOptionSerifBook => 'Със серифи';

  @override
  String get commandOptionSansSerifModern => 'Без серифи';

  @override
  String get commandOptionMonospaceClean => 'Моноширинен';

  @override
  String get commandOptionPagesSwipe => 'Прелистване';

  @override
  String get commandOptionMonospace => 'Моноширинен';

  @override
  String get commandOptionPaginatedSwipe => 'Прелистване';

  @override
  String get commandUiCheck => 'Проверка';

  @override
  String get architectColumnClearance => 'Разстояние от колона';

  @override
  String get architectLevelFormat => 'Единици за коти';

  @override
  String get architectProjectLevelSettings => 'Коти в проекта';

  @override
  String get architectProjectionLevelPoint => 'Посочи точката';

  @override
  String get architectProjectionLevelLabel => 'Изнеси котата';

  @override
  String get architectLevelSymbol => 'Символ';

  @override
  String get architectLevelPlan => 'План';

  @override
  String get architectLevelElevationFilled => 'Плътен триъгълник';

  @override
  String get architectLevelHalfFilled => 'Полуплътен триъгълник';

  @override
  String get architectLevelVertical => 'Вертикална линия';

  @override
  String get architectLevelVerticalFilled => 'Вертикална линия, плътен';

  @override
  String get architectLevelTarget => 'Кръг с квадранти';

  @override
  String get architectLevelDiamond => 'Реперен ромб';

  @override
  String get architectInheritProject => 'От проекта';

  @override
  String get architectPrecision => 'Десетични знаци';

  @override
  String get architectTextPaperHeight => 'Височина на текста (mm на листа)';

  @override
  String get architectTextAlignment => 'Подравняване';

  @override
  String get architectTextLeft => 'Ляво';

  @override
  String get architectTextCenter => 'Центрирано';

  @override
  String get architectTextRight => 'Дясно';

  @override
  String get architectTextWeight => 'Дебелина';

  @override
  String get architectTextRegular => 'Нормален';

  @override
  String get architectTextSemibold => 'Полуполучер';

  @override
  String get architectTextBold => 'Получер';

  @override
  String get architectTextItalic => 'Курсив';

  @override
  String get architectTextUnderline => 'Подчертан';

  @override
  String get architectTextBorder => 'Ограждане с линия';

  @override
  String get architectPolylineOpen => 'Отвори контура';

  @override
  String get architectPolylineEdge => 'Премести сегмент';

  @override
  String get architectDrainInvalidSurface =>
      'Подът не може да се оттича непрекъснато към тази решетка. Промени контура или положението на сифона.';

  @override
  String get architectPolylineClosed => 'Затворен контур';

  @override
  String get architectFenestrationLeafShort => 'Крило';

  @override
  String get architectFenestrationDetailsShort => 'Детайли';

  @override
  String get architectFenestrationTemplates => 'Шаблони';

  @override
  String get architectFenestrationElevationShort => 'Фасада';

  @override
  String get architectFenestrationPlanShort => 'План';

  @override
  String get architectFenestrationTransom => 'Горен прозорец';

  @override
  String get architectFenestrationTransomHeight =>
      'Височина на горния прозорец';

  @override
  String get architectFenestrationDoorBodyHeight => 'Височина на вратата';

  @override
  String get architectFenestrationTotalHeight => 'Общ отвор';

  @override
  String get architectFenestrationName => 'Име';

  @override
  String get architectFenestrationNewWindow => 'Нов прозорец';

  @override
  String get architectFenestrationNewDoor => 'Нова врата';

  @override
  String get architectFenestrationDiscardTitle => 'Незапазени промени';

  @override
  String get architectFenestrationDiscardMessage =>
      'Промените в модела не са запазени.';

  @override
  String get architectFenestrationDiscard => 'Отхвърли';

  @override
  String get architectFenestrationKeepEditing => 'Продължи';

  @override
  String get architectFenestrationSaveError =>
      'Моделът не беше запазен. Опитайте отново.';

  @override
  String get architectFenestrationRedo => 'Повтори';

  @override
  String get architectFenestrationEdit => 'Редактирай модела';

  @override
  String get architectFenestrationInvalidSize => 'Невалиден размер';

  @override
  String get architectFenestrationInfill => 'Пълнеж';

  @override
  String get architectFenestrationProfileDepth => 'Дълбочина на касата';

  @override
  String get architectFenestrationProfileFace => 'Ширина на касата';

  @override
  String get architectFenestration3DShort => '3D';

  @override
  String get architectFenestrationGlazing => 'Остъкляване';

  @override
  String get architectFenestrationGlazingSingleShort => 'Единично';

  @override
  String get architectFenestrationGlazingDoubleShort => 'Двойно';

  @override
  String get architectFenestrationGlazingTripleShort => 'Тройно';

  @override
  String get architectToolSearch => 'Търси инструмент';

  @override
  String get architectToolNoResults => 'Няма намерени инструменти.';

  @override
  String get architectSheetFit => 'Побери листа';

  @override
  String get architectSheetReady => 'Готов за PDF';

  @override
  String get architectSheetCheck => 'Провери листа';

  @override
  String get architectSheetOutside =>
      'Чертеж или заглавието му излиза извън полето на листа. Премести го или намали рамката.';

  @override
  String get architectSheetOverlap =>
      'Чертежите се застъпват. Раздалечи рамките им.';

  @override
  String get architectSheetTitleOverlap =>
      'Чертеж застъпва антетката. Премести го или промени контура му.';

  @override
  String get architectSheetMissingTemplate =>
      'Шаблонът на антетката липсва. Избери шаблон.';

  @override
  String get architectSheetExported => 'PDF файлът е запазен.';

  @override
  String architectSheetScaleAdjusted(int scale) {
    return 'Изгледът е побран в мащаб 1:$scale.';
  }

  @override
  String get architectSheetCrop => 'Изрязване';

  @override
  String get architectSheetCropRectangle => 'Правоъгълник';

  @override
  String get architectSheetCropPolygon => 'Контур';

  @override
  String get architectSheetCropAddPoint => 'Добави точка';

  @override
  String get architectSheetCropRemovePoint => 'Премахни точка';

  @override
  String get architectSheetCropInvalid => 'Контурът се пресича или няма площ.';

  @override
  String get architectSheetPlaceHint => 'Посочи място за чертежа.';

  @override
  String get architectSheetSnap => 'Прилепване';

  @override
  String get architectSheetSelectDrawing => 'Избери чертеж';

  @override
  String get architectSheetCropHint =>
      'Премести границата, за да изрежеш чертежа, без да променяш мащаба. „Побери изгледа“ възстановява целия източник.';

  @override
  String get architectSheetScaleHint =>
      'Мащабът променя и размера на контура. Например от 1:50 към 1:100 ширината и височината намаляват наполовина.';

  @override
  String get architectSheetVisibilityHint =>
      'Видимостта се отнася само за това поставяне.';

  @override
  String get architectSheetFitView => 'Побери изгледа';

  @override
  String get architectSheetExportOrder =>
      'Редът на PDF страниците следва избора ти.';

  @override
  String get architectSheetNoSpace =>
      'Изгледът не се побира в свободното място. Премести или смали чертежите, или го постави свободно.';

  @override
  String get architectSheetPlaceShort => 'Изглед';

  @override
  String get architectCategoryServices => 'Инсталации';

  @override
  String get architectServiceBodies => 'Щрангове';

  @override
  String get architectOpeningCircular => 'Кръгъл';

  @override
  String get architectOpeningCircularHelp =>
      'Кръгъл отвор за канализация, вода или тръби. Две точки задават габарита; диаметърът следва по-късата страна.';

  @override
  String get architectServiceVentSingle => 'Единично вент. тяло';

  @override
  String get architectServiceVentDouble => 'Двойно вент. тяло';

  @override
  String get architectServiceVentTransition => 'Бетонен преход';

  @override
  String get architectServiceCompactVent => 'Компактно LS 1';

  @override
  String get architectServiceCompactTransition => 'Преход LS 1';

  @override
  String get architectServiceCombinedRiser => 'Общ ВиК щранг';

  @override
  String get architectServiceSewer => 'Канал Ø110';

  @override
  String get architectServiceWater => 'Вода Ø32';

  @override
  String get architectServiceDryRiser => 'Сухотръбие DN100';

  @override
  String get architectServiceSleeve => 'Втулка Ø160';

  @override
  String get architectServiceChimney => 'Комин Ø180';

  @override
  String get architectServiceVentHelp =>
      'Бетонни вентилационни тела 300×250×200 или 500×300×200 mm, подредени по височина. Кухи канали. За вентилация.';

  @override
  String get architectServiceTransitionHelp =>
      'Преход от две бетонни тела 500×300×200 mm. Схематичен отвор в преградата свързва страничния канал с основния; проверете конкретния монтажен детайл на производителя.';

  @override
  String get architectServiceCompactHelp =>
      'Габарит по Schiedel LS 1: 355×220 mm, модул 330 mm. Основен канал 200×170 mm и страничен 90×170 mm. Преходът е схематичен.';

  @override
  String get architectServiceCombinedHelp =>
      'Компоновъчна схема 500×250 mm: канал Ø110, тръба Ø50 и две водопроводни тръби Ø32 с изолация и ревизионен капак. Габаритът подлежи на координация по проекта.';

  @override
  String get architectServicePipeHelp =>
      'Куха тръба или втулка с реален вътрешен отвор. Пресечените плочи се изрязват автоматично; размерите са в сантиметри.';

  @override
  String get architectServiceDryHelp =>
      'Вертикална стоманена тръба DN100, външен диаметър 114,3 mm. Компоновъчен елемент; арматурата и пожарната схема се определят по проекта.';

  @override
  String get architectServiceChimneyHelp =>
      'Габарит 360×360 mm и димоход Ø180 по Schiedel ABSOLUT. Куха керамична тръба, изолация, обвивка и проветрива шапка. Надпокривната височина и отстоянията са проектни параметри.';

  @override
  String get architectServiceCap => 'Шапка';

  @override
  String get architectServiceCapNone => 'Без шапка';

  @override
  String get architectServiceCapFlat => 'Плоска';

  @override
  String get architectServiceCapPitched => 'Двускатна';

  @override
  String get architectServiceCapConical => 'Конусна';

  @override
  String get architectServiceAutoHeight => 'До покрива';

  @override
  String get architectServiceAutoHeightHelp =>
      'Височината следва най-високата пресечена покривна повърхност и зададеното излизане над нея. Това е геометрична настройка; нужната височина се определя по проекта.';

  @override
  String get architectServiceAboveRoof => 'Над покрива';

  @override
  String get architectServiceFlueDiameter => 'Димоход Ø';

  @override
  String get architectServiceRoofClearance => 'Фуга при покрива';

  @override
  String get architectServiceVent => 'Отдушник Ø110';

  @override
  String get architectServiceFireplace => 'Камина';

  @override
  String get architectServiceFireplaceHelp =>
      'Компактна камина 550×600 mm с горивна камера, врата, решетка и димоход Ø180. На горните нива се показва само коминът; покривният отвор и обшивката следват преместването ѝ. Компоновъчният габарит е по компактни каминни модули.';

  @override
  String get architectServiceAllStoreys => 'Всички нива';

  @override
  String get architectServiceAllStoreysHelp =>
      'Един непрекъснат елемент от най-ниския етаж до покрива. Изключете, за да започва от нивото на поставяне. Промените и изтриването се правят от нивото на поставяне и обновяват всички планове.';

  @override
  String get architectServiceVentOutletHelp =>
      'Отворен отдушник Ø110 над покрива с водоплътен борд и обшивка. Автоматичната височина и излизането над покрива могат да се променят.';

  @override
  String architectNewPointDistanceTitle(int endpoint) {
    return 'От край $endpoint';
  }

  @override
  String architectNewPointDistanceHelp(int endpoint) {
    return 'Разстояние по стената от край $endpoint. Докоснете за точна стойност.';
  }

  @override
  String get architectNewPointDistanceInvalid =>
      'Точката трябва да е в стената, извън краища и отвори.';

  @override
  String get wallFamilyBrick => 'Тухла';

  @override
  String get wallFamilyAerated => 'Газобетон';

  @override
  String get wallFamilyConcrete => 'Бетон';

  @override
  String get wallFamilyPlasterboard => 'Гипсокартон';

  @override
  String get wallFamilyBrickEps => 'Тухла + EPS';

  @override
  String get wallFamilyBrickWool => 'Тухла + вата';

  @override
  String get wallFamilyAeratedWool => 'Газобетон + вата';

  @override
  String get wallFamilyConcreteWool => 'Бетон + вата';

  @override
  String get wallFamilySandwich => 'Сандвич';

  @override
  String get wallFamilyLogs => 'Трупи';

  @override
  String get compositionDetails => 'Детайли';

  @override
  String get compositionTab => 'Състав';

  @override
  String get compositionPreset => 'Тип';

  @override
  String get compositionTotal => 'Общо';

  @override
  String compositionScopeType(int count) {
    return 'Типът ($count)';
  }

  @override
  String compositionScopeSelection(int count) {
    return 'Избраните ($count)';
  }

  @override
  String get compositionScopeThis => 'Само тази';

  @override
  String get compositionFavorites => 'Любими';

  @override
  String get compositionNoMatches => 'Няма съвпадения';

  @override
  String get railingModel => 'Модел';

  @override
  String get railingLegacy => 'Текущ парапет';

  @override
  String get railingSolidCap => 'Плътен';

  @override
  String get railingSolidStainless => 'Плътен + инокс';

  @override
  String get railingGlassChannel => 'Стъкло · профил';

  @override
  String get railingGlassPosts => 'Стъкло · стойки';

  @override
  String get railingVerticalBars => 'Вертикален';

  @override
  String get railingVerticalSlats => 'Ламели';

  @override
  String get railingHeight => 'Височина';

  @override
  String get railingSolidHeight => 'Плътна част';

  @override
  String get railingTotalHeightHelp =>
      'Обща височина, включително ръкохватката.';

  @override
  String get railingMount => 'Монтаж';

  @override
  String get railingMountTop => 'Отгоре';

  @override
  String get railingMountSide => 'Челно';

  @override
  String get railingHandrailDiameter => 'Ръкохватка Ø';

  @override
  String get railingPostSize => 'Стойка';

  @override
  String get railingPostSpacing => 'Поле до';

  @override
  String get railingGlassThickness => 'Стъкло';

  @override
  String get railingPanelWidth => 'Пано до';

  @override
  String get railingPanelGap => 'Фуга';

  @override
  String get railingBottomGap => 'Долен просвет';

  @override
  String get railingInfillSpacing => 'Стъпка';

  @override
  String get railingInfillWidth => 'Ширина';

  @override
  String get railingInfillDepth => 'Дълбочина';

  @override
  String get railingCopingThickness => 'Шапка';

  @override
  String get railingChannelWidth => 'Ширина профил';

  @override
  String get railingChannelHeight => 'Височина профил';

  @override
  String get railingInvalid => 'Провери размерите на парапета.';

  @override
  String get railingHasOpenings =>
      'Първо премести или премахни вратите и прозорците от стената.';

  @override
  String get railingUnsupportedOpenings =>
      'Този парапет не приема врати или прозорци.';

  @override
  String get roofParapet => 'Борд';

  @override
  String get roofParapetEnable => 'Борд (Парапет)';

  @override
  String get roofParapetAdd => 'Добави борд';

  @override
  String get roofParapetRemove => 'Премахни борд';

  @override
  String get roofParapetHeight => 'Височина на борд';

  @override
  String get roofParapetCore => 'Конструктивен слой';

  @override
  String get roofParapetInsulation => 'Външна изолация';

  @override
  String get roofParapetInteriorFinish => 'Вътрешен слой';

  @override
  String get roofParapetCoping => 'Шапка на борд';

  @override
  String get roofParapetCopingProjection => 'Надстърчане на шапка';

  @override
  String get roofDownpipeType => 'Тип спускане';

  @override
  String get roofDownpipeExternal => 'Външно по фасада';

  @override
  String get roofDownpipeInternal => 'Вътрешно през плочи (ВТ)';

  @override
  String get architectCategoryDecorative => '3D Декорации';

  @override
  String get architectToolDecorativeProfile => 'Профил';

  @override
  String get architectDecorativeFreeform => 'Свободна форма';

  @override
  String get architectDecorativeStrip => 'Плоска ивица';

  @override
  String get architectDecorativeHintStrip =>
      'Начертайте водещата линия по средата на ивицата. Изберете „Завърши“ за отворена ивица или първата точка за затваряне.';

  @override
  String get architectDecorativeInvalidStrip =>
      'Проверете водещата линия и ширината на ивицата.';

  @override
  String get architectToolDecorativeFrame => 'Рамка / Пано';

  @override
  String get architectToolDecorativeArc => 'Дъга / Кръг';

  @override
  String get architectToolDecorativeVoid => 'Отвор';

  @override
  String get architectToolDecorativeLibrary => '3D Студио';

  @override
  String get architectDecorativeDepth => 'Дебелина';

  @override
  String get architectDecorativeLength => 'Дължина';

  @override
  String get architectDecorativeWidth => 'Ширина';

  @override
  String get architectDecorativeHeight => 'Височина';

  @override
  String get architectDecorativeFrameWidth => 'Рамка';

  @override
  String get architectDecorativeSolid => 'Плътно';

  @override
  String get architectDecorativeNormalOffset => 'Отстояние';

  @override
  String get architectDecorativeMaterial => 'Материал';

  @override
  String get architectDecorativeShowOnPlan => 'Показвай в план';

  @override
  String get architectDecorativeShowAllOnPlan => '3D декорации в план';

  @override
  String get architectDecorativeStudioTitle =>
      '3D Студио за декоративни елементи';

  @override
  String get architectDecorativeTabFront => 'Фасада';

  @override
  String get architectDecorativeTabProfile => 'Разрез';

  @override
  String get architectDecorativeTab3D => '3D Изглед';

  @override
  String get architectDecorativeAddHole => 'Изрежи отвор';

  @override
  String get architectDecorativeClearHoles => 'Изчисти отвори';

  @override
  String get architectDecorativeDeleteOpening => 'Изтрий отвора';

  @override
  String get architectDecorativeOverwrite => 'Презапиши';

  @override
  String get architectDecorativeSaveNewProfile => 'Запази като нов профил';

  @override
  String get architectDecorativeSaveLibrary => 'Запази в библиотека';

  @override
  String get architectDecorativeSavedMsg =>
      '3D декоративният елемент е запазен в библиотеката.';

  @override
  String get architectDecorativeTemplates => 'Шаблони';

  @override
  String get architectDecorativePresetCornice => 'Подстрешен корниз';

  @override
  String get architectDecorativePresetWindowFrame => 'Прозоречна рамка';

  @override
  String get architectDecorativePresetWindowSill => 'Подпрозоречен перваз';

  @override
  String get architectDecorativePresetBracket => 'Конзола под стреха';

  @override
  String get architectDecorativePresetKeystone => 'Ключов камък';

  @override
  String get architectDecorativePresetPilaster => 'Пиластър';

  @override
  String get architectDecorativePresetPerforatedPanel => 'Перфорирано пано';

  @override
  String get architectDecorativeMaterialEps => 'Фасаден профил (EPS)';

  @override
  String get architectDecorativeMaterialPlaster => 'Мазилка';

  @override
  String get architectDecorativeMaterialStone => 'Камък';

  @override
  String get architectDecorativeMaterialTimber => 'Дърво';

  @override
  String get architectDecorativeMaterialConcrete => 'Бетон';

  @override
  String get architectDecorativeMaterialMetal => 'Метал';

  @override
  String get architectDecorativeStretchLeft => 'Изтегли наляво';

  @override
  String get architectDecorativeStretchRight => 'Изтегли надясно';

  @override
  String get architectDecorativeEditStudio => '3D Редактор';

  @override
  String get architectDecorativeHintProfile =>
      'Докоснете или щракнете, за да поставите точка. Плъзнете, за да насочите изнесения маркер. Изберете първата точка или „Завърши“, за да затворите контура.';

  @override
  String get architectDecorativeDeleteModel => 'Изтрий модел';

  @override
  String architectDecorativeDeleteModelConfirm(String name) {
    return 'Да се изтрие ли „$name“?';
  }

  @override
  String get architectDecorativePlacePoint => 'Постави точка';

  @override
  String get architectDecorativeInvalidProfile =>
      'Контурът трябва да е затворен и без пресичащи се страни.';

  @override
  String get architectDecorativeHintFrame =>
      'Изберете два диагонални ъгъла за рамка или пано.';

  @override
  String get architectDecorativeHintArc =>
      'Изберете център и радиус за кръгъл детайл.';

  @override
  String get architectDecorativeHintVoid =>
      'Изберете два ъгъла върху декоративен елемент за отвор.';

  @override
  String get architectPropertyStartHeight => 'Начална височина (H1)';

  @override
  String get architectPropertyEndHeight => 'Крайна височина (H2)';

  @override
  String get architectPropertyTiltAngle => 'Наклон на стената (°)';

  @override
  String get architectWallSlopedTop => 'Скосен връх (Калкан)';

  @override
  String get architectWallSlopedTopHelp =>
      'Различна височина в двата края за калкани и скосени стени';

  @override
  String get architectWallClipToRoof => 'Изрязване от покрив';

  @override
  String architectWallCalculatedSlope(String angle, String percent) {
    return 'Наклон: $angle° ($percent%)';
  }

  @override
  String get architectChamfer => 'Скосяване';

  @override
  String get architectFillet => 'Закръгляне в дъга';

  @override
  String get architectChamferDistance => 'Разстояние за скосяване';

  @override
  String get architectFilletRadius => 'Радиус на закръгление';

  @override
  String get architectApplyToAllCorners => 'Приложи за всички ъгли';

  @override
  String get architectApplyToCorner => 'Приложи за този ъгъл';

  @override
  String get architectChamferFilletInvalid =>
      'Точната стойност не се побира или външните страни си противоречат.';

  @override
  String get architectLayers => 'Слоеве';

  @override
  String get architectNewLayer => 'Нов слой';

  @override
  String get architectLayerName => 'Име на слоя';

  @override
  String get architectDeleteLayer => 'Изтриване на слой';

  @override
  String get architectChangeLayer => 'Промяна на слой';

  @override
  String architectCurrentLayer(String name) {
    return 'Текущ слой: $name';
  }

  @override
  String get architectSelectLayer => 'Избери слой';

  @override
  String get architectCannotDeleteStandardLayer =>
      'Стандартните слоеве не могат да се изтриват';

  @override
  String get architectLayerColor => 'Цвят на слоя';

  @override
  String get architectAllLayersVisible => 'Покажи всички слоеве';

  @override
  String get architectLayerWalls => 'Стени';

  @override
  String get architectLayerDoors => 'Врати';

  @override
  String get architectLayerWindows => 'Прозорци';

  @override
  String get architectLayerSlabs => 'Плочи';

  @override
  String get architectLayerRoofs => 'Покриви';

  @override
  String get architectLayerColumns => 'Колони';

  @override
  String get architectLayerBeams => 'Греди';

  @override
  String get architectLayerStairs => 'Стълби';

  @override
  String get architectLayerZones => 'Зони и помещения';

  @override
  String get architectLayerDimensions => 'Оразмеряване';

  @override
  String get architectLayerText => 'Текст и пояснения';

  @override
  String get architectLayerGrid => 'Оси';

  @override
  String get architectLayerHatches => 'Щриховки';

  @override
  String get architectLayerCad => 'Чертожни линии';

  @override
  String get architectLayerDrainage => 'Терен и отводняване';

  @override
  String get architectFindAndSelect => 'Селектиране по признаци';

  @override
  String get architectFindAndSelectHelp =>
      'Филтриране на елементи по признаци по етажи и групова промяна';

  @override
  String get architectScopeAllStoreys => 'Всички етажи';

  @override
  String get architectScopeActiveStorey => 'Текущ етаж';

  @override
  String get architectScopeSpecificStorey => 'Конкретен етаж';

  @override
  String get architectSampleFromSelection => 'Вземи от избрания';

  @override
  String get architectSampleFromSelectionTooltip =>
      'Зареждане на признаците на маркирания на чертежа елемент';

  @override
  String get architectFilterCriteria => 'Признаци за търсене';

  @override
  String architectFilterMatchesCount(int count, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys етажа',
      one: '1 етаж',
    );
    return 'Намерени $count елемента ($_temp0)';
  }

  @override
  String architectFilterMatchesSimple(int count) {
    return '$count съвпадащи елемента';
  }

  @override
  String get architectBatchModify => 'Групова промяна';

  @override
  String architectBatchModifyApply(int count) {
    return 'Приложи промените на $count елемента';
  }

  @override
  String get architectSkinOnly =>
      'Запази зададените размери (Само скин подмяна)';

  @override
  String get architectSkinOnlyDesc =>
      'Прилага новия растер/скин без да променя ширината, височината и парапета';

  @override
  String get architectTargetRasterStyle => 'Нов растер / стил';

  @override
  String get architectCreateCustomRaster => 'Създай нов растер...';

  @override
  String get architectChangeDimensions => 'Промяна на размери';

  @override
  String get architectChangeSpecId => 'Промяна на марка';

  @override
  String get architectNewWidth => 'Нова ширина';

  @override
  String get architectNewHeight => 'Нова височина';

  @override
  String get architectNewSillHeight => 'Нов парапет';

  @override
  String get architectNewSpecId => 'Нова марка (Спецификация)';

  @override
  String get architectSelectMatching => 'Селектирай на текущия етаж';

  @override
  String get architectSwitchStoreyAndSelect => 'Отиди на етажа и селектирай';

  @override
  String get architectOperatorExact => 'Равно (=)';

  @override
  String get architectOperatorGreater => 'По-голямо (>)';

  @override
  String get architectOperatorLess => 'По-малко (<)';

  @override
  String get architectOperatorAny => 'Без значение';

  @override
  String get architectFilterAnyStyle => 'Всички растери / стилове';

  @override
  String architectBatchModifySuccess(int count, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys етажа',
      one: '1 етаж',
    );
    return 'Успешно променени $count елемента на $_temp0';
  }

  @override
  String get architectPreserveDimensionsTooltip =>
      'Запази текущите размери при избор на стил';

  @override
  String get architectCopyElementsByStorey =>
      'Копиране на елементи по етажите...';

  @override
  String get architectCopyToStoreys => 'Копирай по етажи...';

  @override
  String get architectCopyToStoreysTooltip =>
      'Копиране на избраните елементи към други етажи';

  @override
  String get architectManageStoreys => 'Управление на етажи...';

  @override
  String get architectStoreysScreenTitle => 'Етажи и типови разпределения';

  @override
  String get architectCopySourceStorey => 'Изходен етаж (Шаблон)';

  @override
  String get architectCopyTargetStoreys => 'Целеви етажи';

  @override
  String get architectCopyAllStoreyElements => 'Цяло етажно разпределение';

  @override
  String architectCopySelectedOnly(int count) {
    return 'Само избраните елементи ($count)';
  }

  @override
  String get architectCopyModeTitle => 'Режим на пренос';

  @override
  String get architectCopyModeReplace => 'Замяна на съществуващите';

  @override
  String get architectCopyModeReplaceHelp =>
      'Изчиства старите елементи от избраните типове на целевите етажи';

  @override
  String get architectCopyModeMerge => 'Обединяване (добавяне)';

  @override
  String get architectCopyModeMergeHelp =>
      'Запазва съществуващите елементи и добавя новите към тях';

  @override
  String get architectAdjustWallHeightsToStorey =>
      'Адаптирай височината на стените към етажа';

  @override
  String get architectAdjustElevationMarkers =>
      'Преизчисли височинните коти към целевото ниво';

  @override
  String get architectPreserveGroups => 'Запази групите от елементи';

  @override
  String get architectSelectAllAbove => 'Всички над текущия';

  @override
  String get architectSelectAllStoreys => 'Всички етажи';

  @override
  String get architectClearStoreySelection => 'Изчисти';

  @override
  String get architectBatchAddStoreys => 'Генерирай типови етажи...';

  @override
  String get architectBatchAddCount => 'Брой етажи';

  @override
  String get architectBatchAddHeight => 'Височина на етаж (m)';

  @override
  String get architectBatchAddPrefix => 'Префикс на името';

  @override
  String get architectBatchAddButton => 'Генерирай етажи';

  @override
  String get architectCopyElementsButton => 'Копирай елементи';

  @override
  String architectCopySuccess(int count, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys етажа',
      one: '1 етаж',
    );
    return 'Успешно копирани $count елемента към $_temp0';
  }

  @override
  String get architectNoTargetStoreysSelected =>
      'Моля, изберете поне един целеви етаж';

  @override
  String get architectNoElementsSelected => 'Няма избрани елементи за копиране';

  @override
  String get architectCategoryWalls => 'Стени, врати и прозорци';

  @override
  String get architectCategoryColumns => 'Колони';

  @override
  String get architectCategoryBeams => 'Греди';

  @override
  String get architectCategorySlabs => 'Плочи';

  @override
  String get architectCategoryZones => 'Зони и помещения';

  @override
  String get architectCategoryStairsOpenings => 'Стълби и отвори';

  @override
  String get architectCategoryDimensions => 'Оразмеряване и коти';

  @override
  String get architectCategoryDrafting2D => '2D CAD и текстове';

  @override
  String get architectCategoryComponents => 'Компоненти и сифони';

  @override
  String get architectCategoryRoofs => 'Покриви';

  @override
  String get architectStoreyElevationLabel => 'Кота';

  @override
  String get architectStoreyHeightLabel => 'Височина';

  @override
  String architectStoreyElementsCount(int count) {
    return '$count елемента';
  }

  @override
  String get architectAddStoreyAbove => 'Добави горен етаж';

  @override
  String architectDeleteStoreyConfirm(String name) {
    return 'Изтриване на етаж $name? Всички елементи на него ще бъдат изтрити.';
  }

  @override
  String get architectTypicalFloorBadge => 'Типов етаж';

  @override
  String get architectPlanPreviewTitle => 'Преглед на разпределението';

  @override
  String get architectStoreyStackTab => 'Етажен стек';

  @override
  String get architectCopyStoreyTab => 'Копиране';

  @override
  String get architectCopyCategoriesTitle => 'Категории за пренос';

  @override
  String get architectNoDrawnElements => 'Няма начертани елементи';

  @override
  String get commandIconCadUnderlay => 'CAD Подложка (DXF/DWG)';

  @override
  String get commandIconRasterUnderlay =>
      'Растерна подложка (2-точково калибриране)';

  @override
  String get architectToolCategoryUnderlays => 'Подложки';

  @override
  String get architectToolCadUnderlay => 'CAD подложка';

  @override
  String get architectToolCadUnderlayTooltip =>
      'Добави подложка от DWG, DXF, PDF, KCAD или изображение';

  @override
  String get architectToolRasterUnderlay => 'Растерна подложка';

  @override
  String get architectToolRasterUnderlayTooltip =>
      'Вмъкване на сканирана скица, геодезия или PDF с прозрачност и 2-точково калибриране';

  @override
  String get architectLayerCadUnderlay => 'CAD Подложка';

  @override
  String get architectLayerRasterUnderlay => 'Растерна подложка';

  @override
  String get architectLayerGeodesyContours => 'Геодезия и хоризонтали';

  @override
  String get architectCadUnderlayImport => 'Зареди DWG/DXF';

  @override
  String get architectCadUnderlayReplace => 'Обнови / Замени';

  @override
  String get architectCadUnderlayReplaceTooltip =>
      'Замени или обнови с друг DWG/DXF файл без разместване на координатите';

  @override
  String get architectCadUnderlayAutoReload => 'Авто-обновяване';

  @override
  String get architectCadUnderlayAutoReloadTooltip =>
      'Автоматично презареждане при промяна на външния файл';

  @override
  String get architectCadUnderlayOriginLocked => 'Фиксирана база';

  @override
  String get architectCadUnderlayOriginLockedTooltip =>
      'Запазва базовата точка при обновяване или замяна на подложката, за да не се размества';

  @override
  String get architectCadUnderlayReloadNow => 'Обнови';

  @override
  String get architectCadUnderlayLayersFilter => 'DXF Слоеве';

  @override
  String get architectCadUnderlayRemove => 'Премахни подложка';

  @override
  String architectCadUnderlayReloadedNotice(String fileName) {
    return 'CAD подложката е обновена ($fileName)';
  }

  @override
  String architectCadUnderlayLoadedSuccess(String fileName) {
    return 'CAD подложката е заредена ($fileName)';
  }

  @override
  String architectGeodesyBadge(int contours) {
    return 'G-TOPO: $contours хоризонтала';
  }

  @override
  String get architectGeodesyApplyToTerrain => 'Към 3D терен';

  @override
  String architectGeodesyAppliedToTerrainNotice(int count) {
    return 'Прехвърлени $count височинни точки към 3D терена';
  }

  @override
  String get architectCadUnderlayEmptyHint =>
      'Заредете външен DWG/DXF като фонова подложка за текущия етаж';

  @override
  String get architectRasterUnderlayImport => 'Вмъкни снимка / PDF';

  @override
  String get architectRasterUnderlayEmptyHint =>
      'Вмъкнете сканирана геодезия, скица, JPG/PNG или PDF и калибрирайте по 2 точки';

  @override
  String get architectRasterCalibrate2Pt => 'Калибрирай по 2 т.';

  @override
  String get architectRasterCalibrateStep1 =>
      'Кликнете Точка 1 върху растерната подложка';

  @override
  String get architectRasterCalibrateStep2 =>
      'Кликнете Точка 2 върху растерната подложка';

  @override
  String get architectRasterCalibrateCancel => 'Отказ от калибриране';

  @override
  String get architectRasterCalibrateDialogTitle =>
      '2-точково калибриране на мащаб и наклон';

  @override
  String get architectRasterCalibrateRealDistanceLabel =>
      'Реално разстояние между Точка 1 и Точка 2 (m)';

  @override
  String architectRasterCalibrateCurrentDistance(String distance) {
    return 'Текущо измерено разстояние: $distance m';
  }

  @override
  String get architectRasterAlignModeLabel =>
      'Ориентация / Изправяне (Точка 1 → Точка 2)';

  @override
  String get architectRasterAlignKeepAngle =>
      'Запази текущия ъгъл (само мащабиране)';

  @override
  String get architectRasterAlignHorizontal => 'Изправи хоризонтално (0°)';

  @override
  String get architectRasterAlignVertical => 'Изправи вертикално (90°)';

  @override
  String get architectRasterCalibrateApply => 'Калибрирай';

  @override
  String architectRasterCalibratedSuccess(String mmPerPixel) {
    return 'Растерната подложка е калибрирана ($mmPerPixel mm/px)';
  }

  @override
  String get architectRasterOpacityLabel => 'Прозрачност';

  @override
  String get architectRasterLockPosition => 'Заключи';

  @override
  String get architectRasterUnlockPosition => 'Отключи';

  @override
  String get architectRasterResetTransform => 'Нулирай';

  @override
  String get architectRasterSelectPdfPageTitle =>
      'Избор на PDF страница за подложка';

  @override
  String architectRasterPdfPageLabel(int page, int total) {
    return 'Страница $page от $total';
  }

  @override
  String get architectRasterImportPdfButton => 'Импортирай страница';

  @override
  String get architectUnderlayContextMenu => 'Опции на подложката';

  @override
  String get architectUnderlayEdit => 'Редактиране';

  @override
  String get architectUnderlayScale => 'Мащаб';

  @override
  String get architectUnderlayMask => 'Маска / Изрязване';

  @override
  String get architectUnderlayMaskRect => 'Правоъгълна маска';

  @override
  String get architectUnderlayMaskPolygon => 'Полигонална маска';

  @override
  String get architectUnderlayMaskClear => 'Изчисти маската';

  @override
  String get architectUnderlayMaskToggle => 'Включи/Изключи маска';

  @override
  String get architectUnderlayMaskRectPrompt =>
      'Очертайте правоъгълната зона за изрязване на подложката';

  @override
  String get architectUnderlayMaskPolyPrompt =>
      'Кликнете точки за контура на маската. Натиснете \'Готово\' за затваряне.';

  @override
  String get architectUnderlayMaskFinish => 'Готово';

  @override
  String get architectUnderlayMaskCancel => 'Отказ';

  @override
  String get architectUnderlayCadScaleTitle =>
      'Мащаб и единици на CAD подложката';

  @override
  String get architectUnderlayCadScaleUnitsLabel => 'Мерни единици в чертежа';

  @override
  String get architectUnderlayCadScaleMeters => 'Метри (1 единица = 1 m)';

  @override
  String get architectUnderlayCadScaleMm => 'Милиметри (1000 единици = 1 m)';

  @override
  String get architectUnderlayCadScaleCm => 'Сантиметри (100 единици = 1 m)';

  @override
  String get architectUnderlayCadScaleInches => 'Инчове (39.37 единици = 1 m)';

  @override
  String get architectUnderlayCadScaleCustom => 'Потребителски множител';

  @override
  String get architectUnderlayCadScale2Pt => '2-точково калибриране на CAD';

  @override
  String get architectUnderlayEditDialogTitle => 'Настройки на подложката';

  @override
  String architectUnderlayLoadError(String error) {
    return 'Грешка при зареждане на подложката: $error';
  }

  @override
  String get architectUnderlayReposition => 'Репозиционирай';

  @override
  String get architectUnderlayRepositionTooltip =>
      'Репозициониране на CAD подложката чрез избор на нова контролна точка';

  @override
  String get architectUnderlayPickPointTitle =>
      'Избор на контролна точка на подложката';

  @override
  String get architectUnderlayPickPointInstruction =>
      'Придвижете, мащабирайте и посочете пресечна точка на оси, ъгъл или точка за база на вмъкване';

  @override
  String get architectUnderlayPickPointConfirm => 'Потвърди контролна точка';

  @override
  String get architectUnderlaySnapIntersection => 'Пресечна точка';

  @override
  String get architectUnderlaySnapEndpoint => 'Край';

  @override
  String get architectUnderlaySnapMidpoint => 'Среда';

  @override
  String get architectUnderlaySnapCenter => 'Център';

  @override
  String get architectUnderlaySnapNearest => 'Върху елемент';

  @override
  String get architectUnderlayPresetOrigin => 'Координатно начало (0,0)';

  @override
  String get architectUnderlayPresetCenter => 'Център на чертежа';

  @override
  String get architectUnderlayInsertionPrompt =>
      'Посочете точка на вмъкване на чертежа';

  @override
  String get architectUnderlayInsertionConfirm => 'Постави подложката';

  @override
  String get architectUnderlayInsertionCancel => 'Отказ';

  @override
  String get architectUnderlayPlacedSuccess =>
      'CAD подложката е позиционирана успешно';

  @override
  String get architectUnderlayDrag => 'Премести със снап';

  @override
  String get architectUnderlayDragTooltip =>
      'Преместване на подложката чрез избор на опорна точка и прилепване към чертежа';

  @override
  String get architectUnderlayPickBasePoint =>
      'Изберете базова опорна точка от подложката';

  @override
  String get architectUnderlayPickTargetPoint =>
      'Прилепете към точка от чертежа за позициониране';

  @override
  String get architectUnderlayDragSuccess =>
      'Подложката е позиционирана успешно';

  @override
  String architectUnderlayCandidate(String fileName) {
    return 'Подложка: $fileName';
  }

  @override
  String get architectUnderlayBasePoint => 'Опорна точка';

  @override
  String get architectUnderlaySelected => 'Селектирана подложка';

  @override
  String get architectUnderlayPositionAction => 'Позиционирай';

  @override
  String get architectUnderlayPositionTooltip =>
      'Позициониране на подложката чрез избор на точка и придвижване на място';

  @override
  String get architectUnderlayHide => 'Скрий';

  @override
  String get architectUnderlayHideTooltip =>
      'Скриване на подложката от работния плот';

  @override
  String get architectUnderlayHiddenNotice => 'Подложката е скрита';

  @override
  String get architectUnderlayConverting =>
      'Конвертиране и зареждане на подложка...';

  @override
  String get commandIconPathway => 'Алея с бордюр';

  @override
  String get commandIconVegetation => 'Озеленяване и растителност';

  @override
  String get architectCategoryLandscape => 'Ландшафт';

  @override
  String get architectToolTerrain => 'Терен';

  @override
  String get architectToolPathway => 'Алея';

  @override
  String get architectToolVegetation => 'Озеленяване';

  @override
  String get architectToolSiteFence => 'Ограда';

  @override
  String get architectTerrainPropertiesTitle => 'Свойства на терена';

  @override
  String get architectTerrainLandscapeUnderlay => 'Подложка на ландшафта';

  @override
  String get architectTerrainLandscapeUnderlayNone => 'Без връзка';

  @override
  String get architectTerrainLandscapeUnderlayHint =>
      'При преместване на тази подложка в план съществуващият и проектният терен и всички ландшафтни елементи в ситуацията се местят заедно с нея.';

  @override
  String get architectTerrainStateExisting => 'Съществуващ';

  @override
  String get architectTerrainStateProposed => 'Проектен';

  @override
  String get architectTerrainStateExistingFull => 'Съществуващ терен';

  @override
  String get architectTerrainStateProposedFull => 'Проектен терен';

  @override
  String get architectTerrainModeBoundary => 'Контур';

  @override
  String get architectTerrainModeContour => 'Хоризонтал';

  @override
  String get architectTerrainModeSpot => 'Кота Z';

  @override
  String get architectTerrainModePad => 'Площадка';

  @override
  String get architectTerrainPads => 'Площадки';

  @override
  String get architectTerrainPadHost => 'Родителски терен';

  @override
  String get architectTerrainFromGeodesy => 'От геодезия';

  @override
  String get architectTerrainElevationLabel => 'Z=';

  @override
  String architectTerrainSyncedFromGeodesy(int count) {
    return 'Синхронизирани $count геодезически хоризонтали и коти в Съществуващ терен';
  }

  @override
  String get architectPathwayWidth => 'Ширина';

  @override
  String get architectPathwayCurb => 'Бордюр';

  @override
  String get architectPathwayCurbWidth => 'Бордюр B';

  @override
  String get architectPathwayCurbBoth => 'Двустранен';

  @override
  String get architectPathwayCurbLeft => 'Ляв бордюр';

  @override
  String get architectPathwayCurbRight => 'Десен бордюр';

  @override
  String get architectPathwayCurbNone => 'Без бордюр';

  @override
  String get architectPathwayMatStoneSlabs => 'Каменни плочи';

  @override
  String get architectPathwayMatCobblePavers => 'Павета';

  @override
  String get architectPathwayMatTimberDecking => 'Декинг';

  @override
  String get architectPathwayMatGravel => 'Чакъл';

  @override
  String get architectPathwayMatAsphalt => 'Асфалт';

  @override
  String get architectPathwayMatGrassGrid => 'Паркинг елементи';

  @override
  String get architectPathwayClosedPad => 'Площадка';

  @override
  String get architectPathwayRefLeft => 'Ляв ръб';

  @override
  String get architectPathwayRefRight => 'Десен ръб';

  @override
  String get architectPathwayChained => 'Верига';

  @override
  String get architectPathwayFlip => 'Обърни страна';

  @override
  String get architectPathwaySteps => 'Стъпала';

  @override
  String get architectPathwayAutoSteps => 'Авто стъпала';

  @override
  String get architectPathwayAddSteps => 'Добави стъпала';

  @override
  String get architectPathwayStepCount => 'Брой стъпала';

  @override
  String get architectPathwayTreadDepth => 'Ширина стъпало';

  @override
  String get architectPathwayClearSteps => 'Премахни стъпала';

  @override
  String get architectPathwaySelectChain => 'Избери верига';

  @override
  String get architectPathwayNoSteepSlope =>
      'Наклонът е под 5% и не изисква автоматични стъпала';

  @override
  String get architectPlantDeciduousCanopy => 'Широколистно дърво (с клони)';

  @override
  String get architectPlantDeciduousMinimal => 'Широколистно дърво (контур)';

  @override
  String get architectPlantConiferPine => 'Иглолистно (Бор / Смърч)';

  @override
  String get architectPlantColumnarCypress => 'Коловидна Туя / Кипарис';

  @override
  String get architectPlantOrnamentalPalm => 'Декоративно / Палма';

  @override
  String get architectPlantShrubCluster => 'Храстова група';

  @override
  String get architectPlantTrimmedHedge => 'Жив плет';

  @override
  String get architectVegetationModeSingle => 'Единично';

  @override
  String get architectVegetationModeRow => 'Редово';

  @override
  String get architectVegetationModeHedge => 'Жив плет';

  @override
  String get architectVegetationCrownDiameter => 'D=';

  @override
  String get architectVegetationHeight => 'H=';

  @override
  String get architectVegetationRowSpacing => 'Стъпка';

  @override
  String get architectFencePresetPiersAndSlats => 'Колони с хоризонтални дъски';

  @override
  String get architectFencePresetGabionFence => 'Ограда с габиони';

  @override
  String get architectFencePresetGabionRetaining => 'Подпорна стена с габиони';

  @override
  String get architectFencePresetModernLouvers => 'Модерна ламелна ограда';

  @override
  String get architectFencePresetClassicIron => 'Класическа кована с колони';

  @override
  String get architectFencePresetRcRetaining => 'Стоманобетонна подпорна стена';

  @override
  String get architectFenceHeight => 'H=';

  @override
  String get architectFenceThickness => 'B=';

  @override
  String get architectFencePierSpacing => 'Осово';

  @override
  String get architectFenceSlopeStepped => 'Терасовидно';

  @override
  String get architectFenceSlopeSloped => 'По наклона';

  @override
  String get architectLayerTerrainExisting => 'Съществуващ терен';

  @override
  String get architectLayerTerrainProposed => 'Проектен терен';

  @override
  String get architectLayerPathways => 'Алеи и бордюри';

  @override
  String get architectLayerVegetation => 'Озеленяване и огради';

  @override
  String get architectToolContour => 'Хоризонтали';

  @override
  String get architectTerrainModeHole => 'Отвор';

  @override
  String get architectTerrainDatum => 'Кота ±0.00';

  @override
  String get architectTerrainDatumDialogTitle =>
      'Абсолютна геодезическа кота за кота ±0.00';

  @override
  String get architectTerrainAbsoluteElevation => 'Абсолютна кота';

  @override
  String get architectTerrainRelativeElevation => 'Относителна кота';

  @override
  String get architectTerrainPadRelativeElevation => 'Кота спрямо ±0,00';

  @override
  String get architectPlantArtisticLowPoly =>
      'Артистично нискополигонално дърво';

  @override
  String get architectTerrainContourMajor => 'Главен хоризонтал';

  @override
  String get architectTerrainContourClosed => 'Затворен контур';

  @override
  String get architectToolStreet => 'Улица';

  @override
  String get architectStreetRoadWidth => 'Платно';

  @override
  String get architectStreetSidewalkLeft => 'Тротоар ляв';

  @override
  String get architectStreetSidewalkRight => 'Тротоар десен';

  @override
  String get architectStreetMarkings => 'Маркировка';

  @override
  String get architectStreetMarkingDashed => 'Прекъсната';

  @override
  String get architectStreetMarkingSolid => 'Непрекъсната';

  @override
  String get architectStreetMarkingDoubleSolid => 'Двойна';

  @override
  String get architectStreetMarkingNone => 'Без';

  @override
  String get architectStreetCurb => 'Бордюр';

  @override
  String get architectLayerStreets => 'Улици и тротоари';

  @override
  String get homeModules => 'Модули';

  @override
  String get moduleAioViewer => 'Преглед';

  @override
  String get moduleArchitectStudio => 'Архитектура';

  @override
  String get moduleStructuralBim => 'Конструкции';

  @override
  String get architectBlankWorkspace => 'Празен чертеж';

  @override
  String get structuralNewProject => 'Нов конструктивен проект';

  @override
  String get architectProjectsTitle => 'Архитектурни проекти';

  @override
  String get structuralProjectsTitle => 'Конструктивни проекти';

  @override
  String get architectWizardAddOverlay => 'Добави CAD подложка';

  @override
  String get architectWizardChangeOverlay => 'Смени подложка';

  @override
  String get architectWizardRemoveOverlay => 'Премахни подложка';

  @override
  String get architectWizardStoreyOverlay => 'CAD Подложка';

  @override
  String get architectNoProjects =>
      'Все още няма архитектурни проекти. Създайте нов проект или започнете с празен чертеж.';

  @override
  String get structuralNoProjects =>
      'Все още няма конструктивни проекти. Създайте нов проект за конструктивно и сеизмично моделиране.';

  @override
  String get architectLineContinue => 'Продължи';

  @override
  String get architectLineContinueTooltip =>
      'Продължи чертането от последната точка';

  @override
  String get architectWallCurve => 'Извий в арка';

  @override
  String get architectWallCurveTooltip =>
      'Преобразувай правата стена в извита арка';

  @override
  String get architectLineCurve => 'Извий линията';

  @override
  String get architectPolylineCurveSegment => 'Извий сегмента';

  @override
  String get architectSplineClose => 'Затвори сплайн';

  @override
  String get architectSplineOpen => 'Отвори сплайн';

  @override
  String get architectChamferFilletSelectSecond =>
      'Изберете втори елемент за закръгляване / фаска';

  @override
  String get architectMirrorKeepOriginal => 'Запази оригинала';

  @override
  String get architectPreserveWallPosition => 'Запази позицията';

  @override
  String get architectEdgeExtendHint =>
      'Удължаване на съседните страни със запазване на ъглите.';

  @override
  String get architectEdgeExtend => 'Удължи страните';

  @override
  String get architectCornerEdits => 'Ъгли';

  @override
  String get bimExactDistanceInputHelp =>
      'Докосни стойността за точно разстояние.';

  @override
  String get architectPolygonAngleUnlockHelp =>
      'Ъглите на съседните страни се запазват. Докосни за свободна промяна.';

  @override
  String get architectPolygonAngleLockHelp =>
      'Докосни за запазване на ъглите на съседните страни при преместване на ръба.';

  @override
  String get architectPolygonAngleLocked => 'Заключени ъгли';

  @override
  String get architectPolygonAngleFree => 'Свободни ъгли';

  @override
  String architectSlabNumber(int number) {
    return 'Плоча $number';
  }

  @override
  String get architectEllipseFirstRadius => 'Първи радиус';

  @override
  String get architectEllipseSecondRadius => 'Втори радиус';

  @override
  String get architectEllipsePickCenter => 'Посочи център';

  @override
  String get architectEllipsePickFirstAxis => 'Посочи първа полуос';

  @override
  String get architectEllipsePickSecondAxis => 'Посочи втора полуос';

  @override
  String get architectUnderlayUnavailable => 'Файлът на подложката липсва';

  @override
  String get architectCopyDialogTitle => 'Копиране по етажи';

  @override
  String get architectCopyFrom => 'От етаж';

  @override
  String get architectCopyWhat => 'Елементи';

  @override
  String get architectCopyTo => 'Към етажи';

  @override
  String get architectCopyAll => 'Всички';

  @override
  String get architectCopyAbove => 'Над изходния';

  @override
  String get architectCopyNone => 'Нито един';

  @override
  String get architectCopyScopeAll => 'Целият етаж';

  @override
  String architectCopyScopeSelection(int count) {
    return 'Избрани ($count)';
  }

  @override
  String get architectCopySettings => 'Настройки';

  @override
  String get architectCopyReplace => 'Замени';

  @override
  String get architectCopyMerge => 'Добави';

  @override
  String get architectCopyWallHeights => 'Напасни височините на стените';

  @override
  String get architectCopyLevelMarkers => 'Преизчисли котите';

  @override
  String get architectCopyGroups => 'Запази групите';

  @override
  String get architectCopyNewStoreys => 'Нови етажи';

  @override
  String get architectCopyTargetsEmpty =>
      'Добавете етаж, към който да копирате.';

  @override
  String architectCopySummary(int elements, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements елемента',
      one: '1 елемент',
    );
    String _temp1 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys етажа',
      one: '1 етаж',
    );
    return '$_temp0 → $_temp1';
  }

  @override
  String architectCopyReplaceImpact(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ще бъдат заменени $count съществуващи елемента.',
      one: 'Ще бъде заменен 1 съществуващ елемент.',
    );
    return '$_temp0';
  }

  @override
  String get architectCopyBatchInvalid =>
      'Въведете цял брой от 1 до 100 и височина над нула.';

  @override
  String get architectCopyAction => 'Копирай';

  @override
  String architectCopyStoreyName(int number) {
    return 'Етаж $number';
  }

  @override
  String get architectCopyNewStoreysHelp =>
      'Новите етажи се създават при копиране, включително неизбраните като цел.';

  @override
  String architectCopyNewStoreysSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ще бъдат създадени $count нови етажа',
      one: 'Ще бъде създаден 1 нов етаж',
    );
    return '$_temp0';
  }

  @override
  String get architectStoreyReturnDrawing => 'Към чертежа';

  @override
  String get architectStoreyAdd => 'Добави етаж';

  @override
  String get architectStoreyAddSeveral => 'Няколко етажа';

  @override
  String get architectStoreyEdit => 'Редакция';

  @override
  String get architectStoreyNameRequired => 'Въведете име.';

  @override
  String get architectStoreyHeightInvalid => 'Въведете височина над нула.';

  @override
  String get architectStoreyLevelsHelp =>
      'Промяната на височината преизчислява котите на горните етажи.';

  @override
  String get architectStoreyRoofAuto =>
      'Котата на покрива следва най-горния етаж.';

  @override
  String get architectUnderlayOriginalColors => 'Оригинални цветове';

  @override
  String get architectUnderlayAdd => 'Добави';

  @override
  String get architectUnderlayAddTooltip =>
      'Добави подложка от DWG, DXF, PDF, KCAD или изображение';

  @override
  String get architectRasterChooseUnderlay => 'Избери подложка';

  @override
  String get architectUnderlaySettings => 'Настройки';

  @override
  String get architectUnderlayShow => 'Покажи';

  @override
  String get architectUnderlayCrop => 'Изрязване';

  @override
  String get architectCadImportTitle => 'Импорт на CAD подложка';

  @override
  String get architectCadReplaceTitle => 'Замяна на CAD подложка';

  @override
  String get architectCadImportAccept => 'Импорт';

  @override
  String get architectCadReplaceAccept => 'Замени';

  @override
  String get architectCadScaleAuto => 'Автоматично';

  @override
  String get architectCadScaleCurrent => 'Текущ';

  @override
  String get architectCadScaleFromFile => 'Единици от файла';

  @override
  String get architectCadUnitsPerMeter => 'Чертожни единици за метър';

  @override
  String get architectCadScaleEstimated => 'Единиците са оценени по габарита';

  @override
  String get architectCadOrientation => 'Ориентация като в CAD';

  @override
  String get architectCadOrientationHelp =>
      'Преди смяна на ориентацията проверете съвпадението със съществуващите стени и оси.';

  @override
  String get architectCadImportEmpty =>
      'В моделното пространство на файла няма геометрия.';

  @override
  String get architectUnderlayShowCrop => 'Включи изрязването';

  @override
  String get architectUnderlayHideCrop => 'Изключи изрязването';

  @override
  String get architectUnderlayRemoveCrop => 'Премахни изрязването';

  @override
  String get architectUnderlayRectangleCrop => 'Правоъгълник';

  @override
  String get architectUnderlayPolygonCrop => 'Полигон';

  @override
  String get architectUnderlayHideObjects => 'Скрий обекти';

  @override
  String get architectMaskHideArea => 'Скрий зона';

  @override
  String get architectMaskEditCrop => 'Редактирай изрязването';

  @override
  String get architectMaskRectangleHint => 'Посочете два срещуположни ъгъла.';

  @override
  String get architectMaskGripHint =>
      'Посочете ръкохватка, после новата ѝ позиция. За да изберете друга зона, посочете точка в нея.';

  @override
  String get architectUnderlayUnsupportedFormat => 'Неподдържан файлов формат';

  @override
  String get architectUnderlayOriginalLineweights => 'Оригинални дебелини';

  @override
  String get architectUnderlayRotationStart => 'Посочи начало на отсечката';

  @override
  String get architectUnderlayRotationEnd => 'Посочи края на отсечката';

  @override
  String get architectUnderlayAlignAuto => 'Авто';

  @override
  String get architectUnderlayAlignHorizontal => 'По хоризонтала';

  @override
  String get architectUnderlayAlignVertical => 'По вертикала';

  @override
  String get architectUnderlayRotatePlus90 => '+90°';

  @override
  String architectUnderlayRotationReview(String angle) {
    return 'Изправено ($angle°) — провери и приложи';
  }

  @override
  String get architectUnderlayKindGeodetic => 'Геодезическа';

  @override
  String get architectUnderlayKindTechnical => 'Техническа';

  @override
  String get architectUnderlayDisciplineLabel => 'Специалност';

  @override
  String get architectUnderlayDisciplineGeneral => 'Обща';

  @override
  String get architectUnderlayDisciplineStructural => 'Конструкции';

  @override
  String get architectUnderlayDisciplinePlumbing => 'ВиК';

  @override
  String get architectUnderlayDisciplineElectrical => 'ЕЛ';

  @override
  String get architectUnderlayDisciplineHvac => 'ОВК';

  @override
  String get architectUnderlayDisciplineArchitectural => 'Архитектура';

  @override
  String get architectUnderlayChooseCad => 'Избери техническа CAD подложка';

  @override
  String get architectUnderlayAddGeodeticTooltip =>
      'Добави геодезическа подложка за план Ситуация';

  @override
  String get architectUnderlayAddTechnicalTooltip =>
      'Добави техническа подложка (Конструкции, ВиК, ЕЛ и др.)';

  @override
  String get architectStoreyManagerTitle => 'Етажи';

  @override
  String get architectComponentReplace => 'Замени';

  @override
  String get architectComponentReplaceHelp =>
      'Замени от библиотеката със запазване на позицията и завъртането.';

  @override
  String get architectComponentPlacementHelp =>
      'Тапни за позиция и потвърди поставянето. Тапни „Обект“ отново за край; избери обект, за да го преместиш.';

  @override
  String get stairTotalWidth => 'Обща широчина на стълбата';

  @override
  String get architectVisibilityUnderlays => 'Подложки';

  @override
  String get architectGridAddBay => 'Добави поле';

  @override
  String get architectGridRemoveBay => 'Премахни последното поле';

  @override
  String get architectWizardCreatingProject => 'Създаване на проект...';

  @override
  String get architectWizardLoadingUnderlay => 'Зареждане на подложка...';

  @override
  String get architectHatchDeleteConfirmTitle => 'Изтриване на щриховка';

  @override
  String architectHatchDeleteConfirmPrompt(String name) {
    return 'Да се изтрие ли потребителската щриховка „$name“?';
  }

  @override
  String get architectHatchPatternDeleted =>
      'Потребителската щриховка е изтрита.';

  @override
  String architectDecorativeDeleteConfirm(String name) {
    return 'Да се изтрие ли потребителският 3D декоративен елемент „$name“?';
  }

  @override
  String get architectDecorativeDeleted =>
      'Потребителският 3D декоративен елемент е изтрит.';

  @override
  String get architectFactoryPresetProtected =>
      'Фабричните типове не могат да бъдат изтривани.';

  @override
  String get architectBackToPlan => 'Към плана';

  @override
  String get architectView3DShort => '3D';

  @override
  String get architectExitProjectTitle => 'Изход от проекта?';

  @override
  String get architectExitProjectMessage =>
      'Проектът се запазва автоматично. Сигурни ли сте, че искате да излезете?';

  @override
  String get architectExitProjectUnattachedMessage =>
      'Този временен работен екран не е обвързан със запазен проект. Искате ли да излезете?';

  @override
  String get architectExitProjectConfirm => 'Изход';

  @override
  String get architectCategoryStairs => 'Стълби';

  @override
  String get stairQuickFlightWidth => 'Крило';

  @override
  String get stairQuickTotalWidth => 'Общо';

  @override
  String get stairQuickOuterDiameter => 'Външ. Ø';

  @override
  String get stairQuickLanding => 'Площадка';

  @override
  String get stairQuickTread => 'Стъпало b';

  @override
  String get stairQuickRiser => 'Стъпало h';

  @override
  String stairQuickStepsCount(int count) {
    return '$count ст.';
  }

  @override
  String get stairLandingOffset => 'Отместване на рамо';

  @override
  String get stairLandingOffsetHelp =>
      'При П-образно стълбище всяко рамо се измества със зададеното разстояние в противоположна посока. Разминаването между рамената е двойно.';

  @override
  String get stairManualLandingOffset => 'Разминаване при площадката';

  @override
  String get stairManualLandingOffsetHelp =>
      'Мести следващото рамо по оста му и запазва размерите на стъпалата. При нула двете рамена се подравняват при площадката.';

  @override
  String stairNumberedLandingOffset(int number) {
    return 'Разминаване при площадка $number';
  }

  @override
  String stairTargetRisersProgress(int drawn, int target) {
    return '$drawn/$target ст.';
  }

  @override
  String stairRiserRangeWarning(int min, int max) {
    return 'Височината на стъпалото е извън $min–$max cm';
  }

  @override
  String get stairQuickHeight => 'Височина H';

  @override
  String stairQuickWellGap(String gap) {
    return 'Око: $gap';
  }

  @override
  String get stairQuickLandingOffset => 'Отместване';

  @override
  String get architectExportDwgViews => 'DWG чертежи';

  @override
  String get architectExportDwgSheets => 'DWG листове';

  @override
  String get architectExportGeodetic => 'Геодезически координати';

  @override
  String get architectExportGeodeticHint =>
      'Експортира плановете в оригиналните координати на геодезическата подложка';

  @override
  String get architectSiteSetbackClearance => 'Отстояние от ЗООЛ';

  @override
  String get architectSiteBoundaryClearance => 'Отстояние от имотна граница';

  @override
  String get architectSiteClearanceEditHint =>
      'Натисни за точен размер и изместване на ситуацията';

  @override
  String get bimProjectExportStoreyDwg => 'Етаж (DWG)';

  @override
  String get exportStructuralDwg => 'Етаж (DWG)';

  @override
  String get exportStructuralDwgHint => 'Колони, стени, греди, плочи и оси';

  @override
  String get architectToolCeiling => 'Окачен таван';

  @override
  String get architectLayerCeilings => 'Окачени тавани';

  @override
  String get architectCategoryCeilings => 'Окачени тавани';

  @override
  String get architectCeilingArmstrong => 'Армстронг (Растерен)';

  @override
  String get architectCeilingGypsum => 'Гипсокартон';

  @override
  String get architectCeilingProfileT24 => 'T24 видим профил';

  @override
  String get architectCeilingProfileT15 => 'T15 тесен профил';

  @override
  String get architectCeilingProfileConcealed => 'Скрит профил';

  @override
  String get architectCeilingGypsumStandard => 'Стандартен (ГК)';

  @override
  String get architectCeilingGypsumMoisture => 'Влагоустойчив (ВГК)';

  @override
  String get architectCeilingGypsumFire => 'Пожароустойчив (ПГК)';

  @override
  String get architectCeilingGypsumAcoustic => 'Акустичен';

  @override
  String get architectCeilingPlan => 'Тавани и инсталации';

  @override
  String get architectCeilingPlanShort => 'Тавани';

  @override
  String get architectFloorPlanShort => 'Под';

  @override
  String get architectAddCeilingPlan => 'Добави план тавани и инсталации';

  @override
  String get architectRemoveCeilingPlan => 'Премахни план тавани и инсталации';

  @override
  String get architectCeilingDropLabel => 'Спускане от горна плоча';

  @override
  String get architectCeilingClearHeight => 'Светла височина';

  @override
  String get architectCeilingPlenum => 'Пленум';

  @override
  String get architectCeilingBeamConflict => 'Колизия с греда';

  @override
  String get architectCeilingModeRoom => 'По стая';

  @override
  String get architectCeilingModePolygon => 'Полигон';

  @override
  String get architectCeilingCenterGrid => 'Центрирай растера';

  @override
  String get architectCeilingPickOrigin => 'Начало растер';

  @override
  String get architectCeilingPickOriginHint =>
      'Докосни точка за начало на Армстронг растера';

  @override
  String get architectCeilingTileSize => 'Модул пано';

  @override
  String get architectCeilingTileWidth => 'Ширина пано';

  @override
  String get architectCeilingTileLength => 'Дължина пано';

  @override
  String get architectCeilingGridAngle => 'Ъгъл на растера (°)';

  @override
  String get architectCeilingGridCentered => 'Симетрично центриране';

  @override
  String get architectCeilingDoubleBoard => 'Двоен гипсокартон (2×12.5 мм)';

  @override
  String get architectCeilingInsulation => 'Минерална вата над тавана';

  @override
  String get architectCeilingInsulationThickness => 'Дебелина на вата';

  @override
  String get architectCeilingPanelThickness => 'Дебелина на пано/лист';

  @override
  String get architectCeilingCarrierHeight => 'Височина на скара';

  @override
  String get architectCeilingUpperSlab => 'Долен ръб горна плоча';

  @override
  String get architectCeilingUpperSlabEstimated =>
      'Оценка по височина на етажа';

  @override
  String get architectCeilingElevation => 'Кота окачен таван';

  @override
  String get architectCeilingLabel => 'Надпис в плана';

  @override
  String get architectCeilingAutomaticText => 'Върни автоматичния надпис';

  @override
  String architectCeilingGridLabel(int width, int length) {
    return 'Мрежа $width×$length';
  }

  @override
  String get architectCeilingShowLabel => 'Показвай означение';

  @override
  String get architectCeilingShowElevation => 'Показвай H';

  @override
  String get architectCeilingPickRoomFailed =>
      'Не е намерено затворено помещение. Проверете стените или изберете Полигон.';

  @override
  String get architectCeilingPlenumWarning =>
      'Недостатъчен пленум: спускането е по-малко от дебелината на конструкцията.';

  @override
  String architectCeilingBeamConflictDetails(Object count) {
    return 'Колизия с $count греда/греди отгоре.';
  }

  @override
  String get architectCeilingAnchorUpperSlab => 'От горна плоча (Δh)';

  @override
  String get architectCeilingAnchorClearHeight => 'От готов под (H)';

  @override
  String get architectCeilingClearHeightLabel =>
      'Светла височина от готов под (H)';

  @override
  String get architectCeilingUnderRoof => 'Под покрив (автоматично изрязване)';

  @override
  String get architectCeilingFreeSpace => 'Свободно пространство';

  @override
  String get architectCeilingRoofClearance => 'Мин. хлабина до покрив';

  @override
  String get architectCeilingClippedWarning =>
      'Котата е над долния ръб на покрива — таванът се изрязва изцяло.';

  @override
  String get architectCeilingSectionToUpper => 'До горна плоча';

  @override
  String get architectCeilingSectionToRoof => 'До покрив';

  @override
  String get architectCeilingSectionToFloor => 'До готов под';

  @override
  String get architectTerrainModeBoundaryRect => 'Правоъгълник';

  @override
  String get architectTerrainModePickContour => 'Извлечи хоризонтал';

  @override
  String get architectTerrainCreateProposed => 'Създай проектен';

  @override
  String get architectTerrainEditElevation => 'Кота Z';

  @override
  String get architectTerrainPickContourHint =>
      'Задръж и насочи точката върху хоризонтал от подложката';

  @override
  String get architectTerrainNoUnderlayHint =>
      'Първо импортирайте CAD подложка (DXF/DWG), за да извличате хоризонтали';

  @override
  String get architectTerrainCreateBoundaryFirst =>
      'Първо очертайте външната граница на терена';

  @override
  String get architectTerrainContourElevationTitle => 'Кота на хоризонтал';

  @override
  String get architectTerrainContourPropertiesTitle => 'Свойства на хоризонтал';

  @override
  String get architectTerrainSpotElevationTitle => 'Височинна кота';

  @override
  String get architectTerrainSpotPropertiesTitle =>
      'Свойства на височинна кота';

  @override
  String get architectTerrainNoContourAtPoint =>
      'Не е открит хоризонтал под точката';

  @override
  String get architectTerrainProposedCloned =>
      'Проектният терен е създаден от съществуващия';

  @override
  String get architectSplineTraceContour => 'Авто-контур';

  @override
  String get architectSplineTraceContourHint =>
      'Задръжте и насочете върху хоризонтал от подложката, крива или помещение';

  @override
  String get architectSplineNoContourAtPoint =>
      'Не е открит контур под точката';

  @override
  String get architectSplineTraceReady => 'Проследи контур';

  @override
  String get checkNameColumnAxial => 'Нормална сила';

  @override
  String get checkNameSeismicAxial => 'Сеизмичен натиск';

  @override
  String get checkNamePunching => 'Продънване';

  @override
  String get checkNameSlabDeflection => 'Провисване';

  @override
  String get checkNameSlabBending => 'Огъване на плочата';

  @override
  String get checkLevelOk => 'В границата';

  @override
  String get checkLevelNear => 'Близо до границата';

  @override
  String get checkLevelOver => 'Над границата';

  @override
  String get checkLevelUnknown => 'Неоценено';

  @override
  String get checkStale => 'Остаряло';

  @override
  String get checkRunning => 'Проверка…';

  @override
  String get checkPreliminary =>
      'Предварителна еластична оценка, не е нормативна проверка.';

  @override
  String checkAssumptionColumn(String ratio, String limit) {
    return 'Носимоспособност с e0 = max(h/30; 20 mm), армировка $ratio %. Сеизмична граница ν_d ≤ $limit.';
  }

  @override
  String checkAssumptionWall(String ratio, String limit) {
    return 'Носимоспособност с e0 = max(t/30; 20 mm), армировка $ratio %. Сеизмична граница ν_d ≤ $limit.';
  }

  @override
  String checkAssumptionPunching(String ratio) {
    return 'Контролен периметър на 2d, отрязан по ръбовете и отворите на плочата. Приета армировка на плочата $ratio %.';
  }

  @override
  String checkAssumptionDeflection(String factor, String ratio) {
    return 'Еластично провисване × $factor за пълзене и напукване, граница L/$ratio, L = двойно разстояние до най-близката опора.';
  }

  @override
  String checkAssumptionBending(String radius) {
    return 'Изчислителен момент, осреднен на $radius m, спрямо носимоспособността на сечението на плочата.';
  }

  @override
  String checkUnsupportedArea(String area) {
    return 'Без опора: $area m²';
  }

  @override
  String get checkUnsupportedHint =>
      'Тази част от плочата няма опори. Добавете колони или шайби под нея.';

  @override
  String checkSlabReaction(String value) {
    return 'Товар от плочата върху опората: $value kN';
  }

  @override
  String checkAxialTotal(String value) {
    return 'Общ натиск на това ниво: $value kN';
  }

  @override
  String get checkNotAvailable => 'Няма проверка за този елемент';

  @override
  String get checkNameWallShear => 'Сеизмично срязване';

  @override
  String get checkNameStoreyDrift => 'Етажен дрейф';

  @override
  String get checkNameStoreyTorsion => 'Усукване';

  @override
  String checkAssumptionWallShear(String mag, String ratio) {
    return 'Метод на хоризонталните сили (EC8) със случаен ексцентрицитет ±5 % и коефициент $mag. Приета хоризонтална армировка $ratio %.';
  }

  @override
  String get checkAssumptionDrift =>
      'Напукана коравина 0.5·E, граница по EC8 §4.4.3.2: d_r·ν ≤ α·h.';

  @override
  String get checkAssumptionTorsion =>
      'Главни оси на коравина, срязваща деформация в шайбите и фасади в масата. Граници: e0 ≤ 0.30·r и r ≥ l_s.';

  @override
  String get designParamsAction => 'Данни';

  @override
  String get designParamsTitle => 'Данни за проекта';

  @override
  String get designParamsSeismicSection => 'Сеизмична зона (EC8)';

  @override
  String get designParamsAgLabel => 'Ускорение a_gR (g)';

  @override
  String get designParamsAgNotSet => 'Не е зададено';

  @override
  String get designParamsAgCustom => 'Друго';

  @override
  String get designParamsSoilLabel => 'Почва';

  @override
  String get designParamsSoilTooltipA => 'Скала или скалоподобна почва';

  @override
  String get designParamsSoilTooltipB =>
      'Много плътен пясък, чакъл или твърда глина';

  @override
  String get designParamsSoilTooltipC =>
      'Плътен до средноплътен пясък или глина';

  @override
  String get designParamsSoilTooltipD => 'Рохкави пясъци или меки глини';

  @override
  String get designParamsSoilTooltipE => 'Алувиален слой (5–20 m) върху скала';

  @override
  String get designParamsImportanceLabel => 'Значимост';

  @override
  String get designParamsSystemLabel => 'Система';

  @override
  String get designParamsSystemAuto => 'Авто';

  @override
  String get designParamsSystemWall => 'Шайби';

  @override
  String get designParamsSystemFrame => 'Рамка';

  @override
  String get designParamsSystemDual => 'Смесена';

  @override
  String get designParamsSystemLow => 'Ниска дукт.';

  @override
  String get designParamsDriftLabel => 'Дрейф';

  @override
  String get designParamsDriftBrittle => 'Крехки (0.5%)';

  @override
  String get designParamsDriftDuctile => 'Дуктилни (0.75%)';

  @override
  String get designParamsDriftFree => 'Свободни (1.0%)';

  @override
  String get designParamsMaterialsSection => 'Бетон и товари';

  @override
  String get designParamsConcreteLabel => 'Бетон';

  @override
  String get designParamsDeadLabel => 'Пост. G (kN/m²)';

  @override
  String get designParamsLiveLabel => 'Пол. Q (kN/m²)';

  @override
  String get designParamsFacadeLabel => 'Фасада (kN/m)';

  @override
  String get designParamsApply => 'Приложи';

  @override
  String designParamsSpectrumSource(String source, String q) {
    return 'Спектър: $source · q = $q';
  }

  @override
  String get checkBuildingAction => 'Провери';

  @override
  String get checkBuildingTitle => 'Проверка на сградата';

  @override
  String get checkRunFullButton => 'Пълна проверка (0.25 m)';

  @override
  String checkFullDoneBadge(int ms) {
    return '0.25 m · $ms ms';
  }

  @override
  String checkLiveDoneBadge(int ms) {
    return '0.50 m · $ms ms';
  }

  @override
  String get checkSummaryColumns => 'Колони';

  @override
  String get checkSummaryWalls => 'Шайби';

  @override
  String get checkSummarySlabs => 'Плочи';

  @override
  String get checkSummaryTorsion => 'Усукване';

  @override
  String get checkSummarySeismicUnset =>
      'Въведете сеизмична зона за шайби и дрейф';

  @override
  String checkSummaryBaseShear(String fb, String t1, String mass) {
    return 'Базова сила F_b: $fb kN · T₁: $t1 s · Маса: $mass t';
  }

  @override
  String get checkNeeds3dWarning =>
      'Опростеният метод е само ориентир — препоръчва се 3D модален анализ.';

  @override
  String get checkTorsionAdviceEcc =>
      'Добавете коравина от страната на центъра на масите.';

  @override
  String get checkTorsionAdviceFlex =>
      'Добавете шайби по периметъра от двете страни за по-голяма усуквателна коравина.';

  @override
  String get checkSummaryAttentionList => 'Елементи за внимание';

  @override
  String get checkSummaryAllOk =>
      'Всички оценени елементи са в предварителните граници.';

  @override
  String get checkSummaryNoElements =>
      'Поставете плоча, колони или шайби за проверка.';

  @override
  String get architectImportProject => 'Импорт на проект (ZIP)';

  @override
  String get architectImportProjectShort => 'Импорт (ZIP)';

  @override
  String get architectImportProjectPreparing =>
      'Импортиране на проектния пакет…';

  @override
  String architectImportProjectSuccess(String name) {
    return 'Проектът е импортиран: $name';
  }

  @override
  String get architectImportProjectInvalidArchive =>
      'Невалиден или повреден ZIP архив.';

  @override
  String get architectImportProjectMissingManifest =>
      'Този архив не е валиден пакет на архитектурен проект.';

  @override
  String get architectImportProjectUnsupportedType =>
      'Тук могат да се импортират само пакети на архитектурни проекти (.zip).';

  @override
  String get architectImportProjectIntegrityFailed =>
      'Проверката за цялост на пакета е неуспешна или липсват файлове/подложки.';

  @override
  String architectImportProjectFailed(String error) {
    return 'Неуспешен импорт: $error';
  }

  @override
  String get architectTerrainContourInterval => 'Сечение на хоризонталите';

  @override
  String get architectTerrainContourIntervalShort => 'Δh';

  @override
  String get architectTerrainContourIntervalHint =>
      'Вертикална стъпка (Δh) между хоризонталите. 0.00 = автоматично след 2 хоризонтала.';

  @override
  String get architectTerrainEdgeTransition => 'Преход по границата';

  @override
  String get architectTerrainEdgeMatchExisting => 'Съвпада със съществуващ';

  @override
  String get architectTerrainEdgeSlope => 'Откос';

  @override
  String get architectTerrainEdgeRetainingWall => 'Подпорна стена';

  @override
  String get architectTerrainEdgeAutomatic => 'Автоматично';

  @override
  String get architectTerrainSelectedPadEdge => 'Избран ръб';

  @override
  String architectTerrainEdgeAutomaticHint(String height) {
    return 'Полага откос до $height, ако има място. Избери ръб в плана за ръчна настройка на прехода.';
  }

  @override
  String get architectTerrainSlopeRatio => 'Наклон на откоса (1:H)';

  @override
  String get architectSiteOrientBuilding => 'Ориентация';

  @override
  String get architectSiteOrientBuildingTooltip =>
      'Посочи страна от подложката за изправяне на етажите при запазен Истински север на Ситуация';

  @override
  String get architectSiteOrientStartHint => 'Посочи начало на страната';

  @override
  String get architectSiteOrientEndHint => 'Посочи край на страната';

  @override
  String get architectSiteOrientReviewHint =>
      'Използвай 90° за посока нагоре на етажите';

  @override
  String get architectSiteOrientRotate90 => '90°';

  @override
  String get architectSiteOrientRetry => 'Наново';

  @override
  String get architectSiteOrientViewTrueNorth => 'Север';

  @override
  String get architectSiteOrientViewProjectNorth => 'Сграда';

  @override
  String get architectSiteOrientToggleTooltip =>
      'Превключи Ситуация между Истински север и изправена сграда';

  @override
  String get architectSiteOrientExistingBuildingTitle => 'Има начертана сграда';

  @override
  String get architectSiteOrientExistingBuildingBody =>
      'Запази положението на сградата спрямо имота или остави сградата на място в етажния план.';

  @override
  String get architectSiteOrientSiteOnly => 'Запази етажния план';

  @override
  String get architectSiteOrientWithBuilding => 'Запази спрямо имота';

  @override
  String architectSiteOrientApplied(String angle) {
    return 'Ориентацията е зададена (Север $angle°)';
  }

  @override
  String get architectSheetOrientation => 'Ориентация';

  @override
  String get architectSheetOrientationProjectNorth => 'Проектен север';

  @override
  String get architectSheetOrientationTrueNorth => 'Истински север';

  @override
  String get architectSheetOrientationCustom => 'По избор';

  @override
  String get architectUnderlayShareGround => 'Покажи на етажи ≤ ±0.00';

  @override
  String get architectWallMoveExactDistance => 'Точно разстояние';

  @override
  String get architectWallMoveExactDistanceHint =>
      'Разстояние от началната позиция по посоката на преместване. С ± обръщате посоката.';

  @override
  String get architectUnderlayEditOrientation => 'Редакция на ориентацията';

  @override
  String get architectUnderlayResetOrientation => 'Нулиране на ориентацията';

  @override
  String get architectSiteOrientResetDone => 'Ориентацията е нулирана';

  @override
  String get appInfoOverviewSummary =>
      'Бърз офлайн визуализатор за CAD чертежи, 3D инженерни модели, PCB Gerber пакети, векторна графика и стандартни офис документи.';

  @override
  String get appInfoLicensingSectionTitle =>
      'Лицензиране и библиотеки на трети страни';

  @override
  String get appInfoCopyrightNotice => '© 2026 KoTo. Всички права запазени.';

  @override
  String get appInfoAcadrustNotice => 'DWG поддръжка чрез acadrust (MPL-2.0)';

  @override
  String get appInfoOpenJpegNotice =>
      'JPEG 2000 DICOM декомпресия чрез OpenJPEG (2-Clause BSD)';

  @override
  String get appInfoOfflinePrivateNotice =>
      'Без облачни зависимости • 100% офлайн и поверително';

  @override
  String get architectWizardSiteUnderlay => 'Ситуационна подложка (Геодезист)';

  @override
  String get architectWizardAddSiteOverlay => 'Добави геодезическа подложка';

  @override
  String get architectPathwayDraftSharp => 'Остър ъгъл';

  @override
  String get architectPathwayDraftCorner => 'Ъгъл';

  @override
  String get architectPathwayCurveSegment => 'Огъни алеята';

  @override
  String get architectPathwayFlipTooltip =>
      'Обърни страната спрямо водещата линия';

  @override
  String get architectPathwayStopTooltip => 'Завърши чертането на алея';

  @override
  String get architectPathwaySharpCornerTooltip => 'Остър ъгъл при завои';

  @override
  String get architectPathwayDrawingMode => 'Режим на чертане';

  @override
  String get architectPathwaySlopePercent => 'Наклон (%)';

  @override
  String architectPathwaySlopeAutoHint(String slope) {
    return 'Авто (по терен): $slope%';
  }

  @override
  String get architectPathwaySlopeAutoReset => 'По терен';

  @override
  String architectPathwaySlopeSummary(String length, String rise) {
    return 'Дължина $length · Денивелация $rise';
  }

  @override
  String get architectPathwayMaterialLabel => 'Настилка';

  @override
  String get architectPathwayThickness => 'Дебелина';

  @override
  String get architectPathwayCurbHeight => 'Височина бордюр';

  @override
  String get architectPathwayElevationOffset => 'Надвишение над терен';

  @override
  String get architectTextures => 'Текстури';

  @override
  String get architectTextureInterior => 'Вътрешна';

  @override
  String get architectTextureDefault => 'Стандартна';

  @override
  String get architectTexturePlaster => 'Мазилка';

  @override
  String get architectTextureBrick => 'Тухла';

  @override
  String get architectTextureConcrete => 'Бетон';

  @override
  String get architectTextureOak => 'Дъб';

  @override
  String get architectTextureCeramic => 'Керамика';

  @override
  String get architectTextureStone => 'Камък';

  @override
  String get architectTextureClayTiles => 'Керемиди';

  @override
  String get architectTextureSlate => 'Шисти';

  @override
  String get architectTextureSeam => 'Фалцова ламарина';

  @override
  String get desktopInspectorTitle => 'Инспектор';

  @override
  String get desktopInspectorTooltip => 'Покажи/скрий панел Инспектор (Ctrl+I)';

  @override
  String get desktopInspectorActiveTool => 'Активен инструмент';

  @override
  String get desktopInspectorActiveStorey => 'Активен етаж';

  @override
  String desktopInspectorStoreyCounts(int walls, int columns, int slabs) {
    return '$walls стени · $columns колони · $slabs плочи';
  }

  @override
  String desktopInspectorSelectionCount(int count) {
    return '$count избрани елемента';
  }

  @override
  String get desktopInspectorNoSelectionHint =>
      'Изберете елемент за преглед на свойствата или провлачете DWG, DXF, PDF или изображение върху чертежа.';

  @override
  String get desktopInspectorDropHint =>
      'Провлачете DWG, DXF, PDF или изображение';

  @override
  String get desktopInspectorDimensions => 'Размери';

  @override
  String get desktopInspectorActions => 'Действия';

  @override
  String get desktopStatusSnapShort => 'Прилепване';

  @override
  String desktopStatusSelectedCount(int count) {
    return '$count избр.';
  }

  @override
  String get architect3dSpotZHint =>
      'Докоснете Кота Z за редакция или терена за нова';

  @override
  String get architect3dSpotZMoveHint =>
      'Докоснете терена за преместване на Кота Z';

  @override
  String get architect3dLevelMoveHint =>
      'Докоснете 3D повърхност за преместване на котата';

  @override
  String get architectAxisAutoAlignExtents => 'Подравняване на краищата';

  @override
  String get architectAxisAutoAlignExtentsHelp =>
      'Автоматично подравняване на краищата на успоредните оси';

  @override
  String get architectAxisAlignPromptTitle => 'Подравняване на оста?';

  @override
  String get architectAxisAlignPromptMessage =>
      'Да се подравнят ли краищата на новата ос по успоредните оси?';

  @override
  String get architectAxisAlignConfirm => 'Подравни';

  @override
  String get architectAxisKeepDrawn => 'Запази';

  @override
  String get architectAxisDistance => 'Разстояние между оси';

  @override
  String get architectAxisBubbleStart => 'Балон в началото';

  @override
  String get architectAxisBubbleEnd => 'Балон в края';

  @override
  String get architectAxesFromWalls => 'От стени';

  @override
  String get projectRegistrySearch => 'Търси проект';

  @override
  String get projectRegistryNoMatches => 'Няма съвпадения';

  @override
  String get projectRegistryFilters => 'Филтри';

  @override
  String get projectRegistryGroupByYear => 'Групиране по година';

  @override
  String get projectRegistrySettlement => 'Населено място';

  @override
  String get projectRegistryCadastralId => 'Кадастрален идентификатор';

  @override
  String get projectRegistryRequired => 'Задължително поле';

  @override
  String get projectRegistryInvalidYear => 'Въведи четирицифрена година';

  @override
  String get projectRegistryStatus => 'Статус';

  @override
  String get projectRegistryActive => 'Активен';

  @override
  String get projectRegistryCompleted => 'Завършен';

  @override
  String get projectRegistryArchived => 'Архивиран';

  @override
  String get projectRegistryDetails => 'Данни';

  @override
  String get projectRegistryDocuments => 'Документи';

  @override
  String get projectRegistryIncoming => 'Входящи';

  @override
  String get projectRegistryWorking => 'Работни';

  @override
  String get projectRegistryIssued => 'Издадени';

  @override
  String get projectRegistryAttach => 'Прикачи файл';

  @override
  String get projectRegistryEmptyDocuments => 'Няма прикачени файлове';

  @override
  String get projectRegistryOpenFailed => 'Файлът не може да бъде отворен.';

  @override
  String get projectRegistryAttachFailed => 'Файлът не е добавен към досието.';

  @override
  String get projectRegistrySaveFailed => 'Данните за проекта не са записани.';

  @override
  String get projectRegistryArchiveExport => 'Запази и в досието';

  @override
  String get projectRegistryArchiveExportFailed =>
      'Експортираният файл е записан. Копието в досието не е записано. Можеш да прикачиш файла от раздел „Документи“.';
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get stairLandingPart => 'Landing';

  @override
  String get stairPerimeterHint =>
      'Trace the outside edge. Choose flight or landing.';

  @override
  String get stairPerimeterPickEndpoint => 'Pick the end of the segment.';

  @override
  String get stairRejectSegment => 'Discard segment';

  @override
  String get stairCustom => 'Freeform';

  @override
  String get stairSetupTitle => 'Freeform stair';

  @override
  String get stairSetupConfirm => 'Confirm';

  @override
  String get stairCustomLayout => 'Stair layout';

  @override
  String get stairEditLayout => 'Edit shape';

  @override
  String get stairFlight => 'Flight';

  @override
  String get stairCell => 'Cell';

  @override
  String stairFlightNumber(int number) {
    return 'Flight $number';
  }

  @override
  String stairLandingNumber(int number) {
    return 'Landing $number';
  }

  @override
  String get stairPickStart =>
      'Pick the flight start; after a landing, pick its exit edge.';

  @override
  String get stairPickEnd =>
      'Pick the flight end. Its length follows the common going.';

  @override
  String get stairDrawCell =>
      'Draw the clear cell boundary, then close the contour.';

  @override
  String get stairDrawLanding =>
      'Draw the landing boundary, including both connection edges.';

  @override
  String get stairEditHint => 'Select a part.';

  @override
  String get stairEditHelp =>
      'Drag grips, tap for exact dimensions; hold a vertex to remove it.';

  @override
  String get stairInsertVertex => 'Add vertex';

  @override
  String get stairLayoutClearanceError =>
      'The landing has a narrow passage between the flights.';

  @override
  String get stairCloseContour => 'Close contour';

  @override
  String get stairContour => 'Contour';

  @override
  String get stairRun => 'Run';

  @override
  String get stairDirection => 'Direction';

  @override
  String get stairLockRun => 'Fix length';

  @override
  String get stairLockCount => 'Fix risers';

  @override
  String get stairLockGoing => 'Fix going';

  @override
  String get stairAcceptFit => 'Accept fit';

  @override
  String get stairFitProposal =>
      'Review the proposed going and riser counts before accepting.';

  @override
  String get stairLayoutPolygonError =>
      'The contour must be closed, with no crossing edges.';

  @override
  String get stairLayoutConnectionError =>
      'Connect the full flight width to a landing edge.';

  @override
  String get stairLayoutCellError => 'This part extends outside the cell.';

  @override
  String get stairLayoutLengthError =>
      'The fixed lengths do not fit a common going. Adjust a length or unlock a parameter.';

  @override
  String get stairLayoutTotalError =>
      'The flights do not match the fixed total riser count.';

  @override
  String get stairLayoutCollisionError =>
      'A landing overlaps its adjoining flight.';

  @override
  String stairSuggestedRun(String length) {
    return 'Compatible run: $length';
  }

  @override
  String get stairHeadroomModelHelp =>
      'Checks modelled slabs, their openings and upper stair parts. Other obstacles still require review.';

  @override
  String get architectWallAxisSpacing => 'Between axes';

  @override
  String get architectWallAxisRadius => 'Axis radius';

  @override
  String get architectWallAxisSetback => 'Axis setback';

  @override
  String get architectWallOperationAxisHelp =>
      'Wall operations use the core axes, independently of the drawing reference. Clear dimensions are measured between finished faces.';

  @override
  String get architectWallAngleLocked => 'Angle locked';

  @override
  String get architectWallAngleFree => 'Free angle';

  @override
  String get architectWallAngleUnlockHelp =>
      'Unlock the angle for a small sideways correction of the endpoint. Moving the whole wall remains available.';

  @override
  String get architectWallAngleLockHelp =>
      'Lock the current angle to lengthen or shorten the wall without rotating it. Moving the whole wall remains available.';

  @override
  String get appTitle => 'KoToViewer';

  @override
  String get language => 'Language';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get systemDefault => 'System Default';

  @override
  String get cancel => 'Cancel';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get ok => 'OK';

  @override
  String get save => 'Save';

  @override
  String get search => 'Search';

  @override
  String get share => 'Share';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get clear => 'Clear';

  @override
  String get error => 'Error';

  @override
  String get toggleTheme => 'Toggle Theme';

  @override
  String get about => 'About';

  @override
  String get supportDeveloper => 'Support Developer';

  @override
  String get coordinateSettings => 'Coordinate System Settings';

  @override
  String get homeBannerTitle => 'Open Drawings, Models & Documents';

  @override
  String get browseFiles => 'Browse Files';

  @override
  String get recentFiles => 'Recent Files';

  @override
  String get customFolder => 'Custom Folder';

  @override
  String get addFolder => 'Add Folder';

  @override
  String get noFilesFound => 'No files found';

  @override
  String get searchFilesHint => 'Search files...';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortByDate => 'Date Modified';

  @override
  String get sortByName => 'File Name';

  @override
  String get categories => 'Categories';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryCad2d => '2D CAD';

  @override
  String get categoryCad3d => '3D Models';

  @override
  String get categoryPcb => 'PCB & Hardware';

  @override
  String get categoryRoutes => 'Routes & Maps';

  @override
  String get recentlyOpenedSubtitle => 'Recently opened files';

  @override
  String get categoryDocuments => 'Documents';

  @override
  String get categoryMedical => 'Medical (DICOM)';

  @override
  String get categoryImages => 'Images';

  @override
  String get categoryVideo => 'Video';

  @override
  String get loadingFile => 'Loading file...';

  @override
  String get loadingPdf => 'Loading PDF document...';

  @override
  String get loadingPresentation => 'Loading presentation...';

  @override
  String get loadingCad => 'Loading CAD drawing...';

  @override
  String get convertingDwg => 'Opening DWG...';

  @override
  String get loadingWordDoc => 'Loading Word document...';

  @override
  String get loadingSpreadsheet => 'Loading spreadsheet...';

  @override
  String get loading3dModel => 'Loading 3D model...';

  @override
  String get loadingEbook => 'Loading e-book...';

  @override
  String get loadingEbookFb2 => 'Loading book (FB2)...';

  @override
  String get loadingComic => 'Loading comic book...';

  @override
  String get loadingDicom => 'Loading DICOM study...';

  @override
  String get statusPreparingPages => 'Preparing and analyzing pages...';

  @override
  String get statusScanningSeries => 'Scanning series, slices & metadata...';

  @override
  String get statusTriangulatingMesh =>
      'Triangulating and building polygon mesh...';

  @override
  String get statusIndexingWorksheet =>
      'Indexing worksheets, cells, and formulas...';

  @override
  String get statusDecodingEbook => 'Decoding text, chapters, and content...';

  @override
  String get statusAnalyzingCad =>
      'Analyzing CAD layers, blocks, and geometry...';

  @override
  String get statusParsingWord => 'Parsing pages, formatting, and tables...';

  @override
  String get statusOpeningFile => 'Opening file...';

  @override
  String get statusExtractingStructure => 'Extracting archive structure...';

  @override
  String statusExtractingPage(int current, int total) {
    return 'Extracting page $current of $total...';
  }

  @override
  String get statusFinalizingPages => 'Finalizing pages...';

  @override
  String get statusIndexingPages => 'Indexing pages...';

  @override
  String statusReadingFile(String sizeMb) {
    return 'Reading file ($sizeMb MB)...';
  }

  @override
  String get fitWidth => 'Fit Width';

  @override
  String get fitPage => 'Fit Page';

  @override
  String get fitHeight => 'Fit Height';

  @override
  String get jumpToPage => 'Jump to Page';

  @override
  String get firstPage => 'First Page';

  @override
  String get lastPage => 'Last Page';

  @override
  String get previousPage => 'Previous Page';

  @override
  String get nextPage => 'Next Page';

  @override
  String pageIndicator(int current, int total) {
    return 'Page $current of $total';
  }

  @override
  String enterPageNumber(int total) {
    return 'Enter page number (1 - $total)';
  }

  @override
  String get zoomIn => 'Zoom In';

  @override
  String get zoomOut => 'Zoom Out';

  @override
  String get resetZoom => 'Reset Zoom';

  @override
  String get rotate => 'Rotate';

  @override
  String get reflowMode => 'Reading Mode (Reflow)';

  @override
  String get outline => 'Outline';

  @override
  String get thumbnails => 'Thumbnails';

  @override
  String get layers => 'Layers';

  @override
  String get displaySettings => 'Display Settings';

  @override
  String get coordinateSystem => 'Coordinate System';

  @override
  String get exportDxf => 'Export DXF';

  @override
  String get measure => 'Measure';

  @override
  String get annotations => 'Annotations';

  @override
  String get wireframe => 'Wireframe';

  @override
  String get shaded => 'Shaded';

  @override
  String get resetView => 'Reset View';

  @override
  String get rasterPreview => 'Raster Preview (Embedded)';

  @override
  String get previewOnly => 'Preview-only';

  @override
  String get encoding => 'Encoding';

  @override
  String get wrapLines => 'Wrap Lines';

  @override
  String get fontSize => 'Font Size';

  @override
  String get lineSpacing => 'Line Spacing';

  @override
  String get fontFamily => 'Font Family';

  @override
  String get theme => 'Theme';

  @override
  String get tableOfContents => 'Table of Contents';

  @override
  String get sheet => 'Sheet';

  @override
  String get columns => 'Columns';

  @override
  String get rows => 'Rows';

  @override
  String get windowLevel => 'Window / Level';

  @override
  String get invert => 'Invert';

  @override
  String get panZoom => 'Pan / Zoom';

  @override
  String resumedAtPage(int page, int total) {
    return 'Resumed at Page $page of $total';
  }

  @override
  String get fileNotFoundOrInaccessible =>
      'File not found or cannot be accessed.';

  @override
  String get comicRar5NotSupported =>
      'This CBR file is compressed using RAR5, which is not supported by the built-in decompressor. Please convert to .cbz (ZIP) for full compatibility.';

  @override
  String get comicRarNotSupported =>
      'This CBR file uses RAR compression, which is not supported by the built-in decompressor. Please convert to .cbz (ZIP) format.';

  @override
  String get comicArchiveCorrupted =>
      'Comic book archive is corrupted or unreadable.';

  @override
  String get comicAutoplay => 'Autoplay';

  @override
  String get comicAutoplayStart => 'Start Autoplay';

  @override
  String get comicAutoplayPause => 'Pause Autoplay';

  @override
  String get comicAutoplayResume => 'Resume Autoplay';

  @override
  String get comicAutoplayStop => 'Stop Autoplay';

  @override
  String get comicAutoplaySettings => 'Autoplay Settings';

  @override
  String get comicAutoplayPageDuration => 'Page Duration';

  @override
  String get comicAutoplayScrollSpeed => 'Webtoon Scroll Speed';

  @override
  String comicAutoplaySeconds(int seconds) {
    return '${seconds}s';
  }

  @override
  String comicAutoplaySpeedPx(int speed) {
    return '$speed px/s';
  }

  @override
  String get comicAutoplayLoop => 'Loop from Beginning';

  @override
  String get comicAutoplayPauseOnZoom => 'Pause when Zoomed';

  @override
  String get comicAutoplayEndReached => 'Reached the end of the comic.';

  @override
  String get comicAutoplayPausedForZoom => 'Paused (Zoomed)';

  @override
  String unsupportedFileFormat(String name) {
    return 'Unsupported file format: $name';
  }

  @override
  String get convertingDwgTitle => 'Converting DWG...';

  @override
  String get convertingDwgMessage => 'Converting DWG to DXF for viewing';

  @override
  String get convertingPresentationTitle => 'Converting Presentation...';

  @override
  String get convertingPresentationMessage =>
      'Converting presentation to PDF for viewing';

  @override
  String errorLoadingSpreadsheet(String error) {
    return 'Error loading Excel file: $error';
  }

  @override
  String errorLoadingMarkdown(String error) {
    return 'Error loading markdown: $error';
  }

  @override
  String errorReadingWordDocument(String error) {
    return 'Error reading Word document: $error';
  }

  @override
  String errorReadingTextFile(String error) {
    return 'Error reading text file: $error';
  }

  @override
  String get resumedReadingPosition => 'Resumed reading position';

  @override
  String get woffNotSupported =>
      'WOFF/WOFF2 preview is not supported. Please convert to TTF or OTF first.';

  @override
  String errorLoading3dModel(String error) {
    return 'Error loading 3D model: $error';
  }

  @override
  String get failedToParse3dMesh => 'Failed to parse 3D mesh.';

  @override
  String get retry => 'Retry';

  @override
  String get bimStoreysAndCategories => 'BIM Storeys & Categories';

  @override
  String get properties3d => '3D Properties';

  @override
  String get dragMode => 'Drag / Pan';

  @override
  String get orbitMode => 'Rotate / Orbit';

  @override
  String get dragModelTooltip => 'Drag to move model';

  @override
  String get rotateModelTooltip => 'Drag to rotate model';

  @override
  String get dragModeActive => 'Drag Mode Active';

  @override
  String get flyMode => 'Walk / Fly';

  @override
  String get flyModeTooltip => 'Free fly & walkthrough mode (ArchiCAD / BIMx)';

  @override
  String get flyModeActive => 'Walk / Fly Mode (BIMx)';

  @override
  String errorLoadingDxf(String error) {
    return 'Error opening DXF file: $error';
  }

  @override
  String errorLoadingCad(String error) {
    return 'Error opening drawing: $error';
  }

  @override
  String failedToSaveDxf(String error) {
    return 'Failed to save DXF: $error';
  }

  @override
  String savedDxf(String name) {
    return 'Saved DXF: $name';
  }

  @override
  String errorImportingDxf(String error) {
    return 'Error importing DXF: $error';
  }

  @override
  String importedDxfSuccess(int count, String name) {
    return 'Successfully imported $count entities from $name';
  }

  @override
  String get fitScreen => 'Fit Screen';

  @override
  String printPreviewUnavailable(String error) {
    return 'Print preview unavailable: $error';
  }

  @override
  String errorReadingHpgl(String error) {
    return 'Error reading HPGL plotter file: $error';
  }

  @override
  String errorReadingPcb(String error) {
    return 'Error reading PCB project: $error';
  }

  @override
  String errorReadingCdr(String error) {
    return 'Error reading CorelDRAW file: $error';
  }

  @override
  String couldNotExportPng(String error) {
    return 'Could not export PNG: $error';
  }

  @override
  String printError(String error) {
    return 'Print error: $error';
  }

  @override
  String errorReadingEps(String error) {
    return 'Error reading EPS file: $error';
  }

  @override
  String errorLoadingSvg(String error) {
    return 'Error loading SVG: $error';
  }

  @override
  String errorLoadingRoute(String error) {
    return 'Could not load route file: $error';
  }

  @override
  String centeredOnWaypoint(String name) {
    return 'Centered on: $name';
  }

  @override
  String dicomParseError(String error) {
    return 'DICOM Parse Error: $error';
  }

  @override
  String errorLoadingDicom(String error) {
    return 'Error loading DICOM study: $error';
  }

  @override
  String get dicomReferenceLines => 'Cross-Reference Lines';

  @override
  String get dicomLayout => 'Layout';

  @override
  String errorLoadingEbook(String error) {
    return 'Error loading e-book: $error';
  }

  @override
  String get couldNotDecodePsd => 'Could not decode PSD composite image.';

  @override
  String errorPickingFolder(String error) {
    return 'Error picking folder: $error';
  }

  @override
  String get pleaseSelectSupportedFile =>
      'Please select a supported CAD, PCB, 3D, Vector, or Document file.';

  @override
  String couldNotOpenFilePicker(String error) {
    return 'Could not open file picker: $error';
  }

  @override
  String errorSharingFile(String error) {
    return 'Error sharing file: $error';
  }

  @override
  String get singlePageModeTooltip => 'Single Page Mode (Tap for Continuous)';

  @override
  String get continuousModeTooltip => 'Continuous Mode (Tap for Single Page)';

  @override
  String get singlePageLabel => 'Single Page';

  @override
  String get continuousLabel => 'Continuous';

  @override
  String get viewMode => 'View Mode:';

  @override
  String get singlePageSwipe => 'Single Page (Swipe)';

  @override
  String get continuousScroll => 'Continuous Scroll';

  @override
  String archiveFilesCount(int count) {
    return 'Archive Files ($count)';
  }

  @override
  String get openArchiveFile => 'Open';

  @override
  String get unsupportedArchiveFormat =>
      'Direct preview is not supported for this file format.';

  @override
  String extractingFile(String name) {
    return 'Opening $name...';
  }

  @override
  String get videoViewerTitle => 'Video Player';

  @override
  String get videoLoopOn => 'Loop enabled';

  @override
  String get videoLoopOff => 'Loop disabled';

  @override
  String get presentationMode => 'Start Presentation';

  @override
  String get nextProjectItem => 'Next File';

  @override
  String get prevProjectItem => 'Previous File';

  @override
  String get projectOverview => 'Project Assets';

  @override
  String get uploadViaWifi => 'Upload via Wi-Fi';

  @override
  String get receiveFiles => 'Receive Files';

  @override
  String get receiveFilesSubtitle =>
      'Upload files from browser over local network';

  @override
  String get receivedFiles => 'Received Files';

  @override
  String get openFile => 'Open';

  @override
  String get hideFromPresentation => 'Hide from presentation';

  @override
  String get includeInPresentation => 'Include in presentation';

  @override
  String get hiddenInPresentation => 'Hidden';

  @override
  String fileHiddenNotification(String name) {
    return '\"$name\" hidden from presentation';
  }

  @override
  String fileIncludedNotification(String name) {
    return '\"$name\" included in presentation';
  }

  @override
  String get unhideAllFiles => 'Include all files';

  @override
  String get allFilesIncludedNotification =>
      'All files are now included in the presentation';

  @override
  String hiddenFilesFilter(int count) {
    return 'Hidden ($count)';
  }

  @override
  String get allFilesHiddenWarning =>
      'All files are hidden from the presentation. Please include at least one file.';

  @override
  String get fileSkippedInPresentation => 'Skipped in presentation';

  @override
  String get checkForUpdates => 'Check for Updates';

  @override
  String get checkingForUpdates => 'Checking for updates...';

  @override
  String get updateAvailableTitle => 'Update Available';

  @override
  String get updateAvailableMessage =>
      'A new version of KoToViewer is available on Google Play.';

  @override
  String get updateNow => 'Update Now';

  @override
  String get updateDownloadedSnackbar =>
      'A new version has been downloaded. Restart the app to apply it.';

  @override
  String get restartToUpdate => 'Restart';

  @override
  String get appUpToDate => 'You are using the latest version of KoToViewer.';

  @override
  String get updateCheckFailed =>
      'Could not check for updates via Google Play.';

  @override
  String get openPlayStore => 'Open Google Play';

  @override
  String get debugTestingNote =>
      'In debug / local build, Google Play In-App Updates require installation via Play Store (Internal Testing track or Internal App Sharing).';

  @override
  String get simulateUpdate => 'Simulate Update (Debug)';

  @override
  String get localAppFolder => 'Uploaded Files';

  @override
  String get localAppFolderSubtitle => 'App local storage';

  @override
  String get deleteFileTitle => 'Delete File';

  @override
  String deleteFileConfirm(String name) {
    return 'Are you sure you want to permanently delete \"$name\" from app storage?';
  }

  @override
  String get delete => 'Delete';

  @override
  String get fileDeleted => 'File deleted';

  @override
  String get removeFromRecent => 'Remove from recent';

  @override
  String get pdfFormFilling => 'Fill PDF Form';

  @override
  String pdfFormFieldsCount(int count) {
    return '$count fields';
  }

  @override
  String get pdfNoFormFields =>
      'This document contains no interactive form fields.';

  @override
  String get pdfFormSaved => 'Form saved successfully!';

  @override
  String get pdfFormFlatten => 'Flatten form after saving (Lock fields)';

  @override
  String get pdfFormFlattenTooltip =>
      'Values will become static text and fields cannot be edited further.';

  @override
  String get pdfFormSaveAsCopy => 'Save as new file...';

  @override
  String get pdfFormSaveOverwrite => 'Save';

  @override
  String get pdfDigitalCertificates => 'Digital Certificates & Signatures';

  @override
  String get pdfNoDigitalCertificates =>
      'This document does not contain a digital certificate or embedded electronic signature.';

  @override
  String get pdfSignedBy => 'Signed by:';

  @override
  String get pdfIssuer => 'Issuer (CA):';

  @override
  String get pdfSignDate => 'Signing Date:';

  @override
  String get pdfValidFrom => 'Valid from:';

  @override
  String get pdfValidTo => 'Valid to:';

  @override
  String get pdfSignatureValid => 'Valid Certificate';

  @override
  String get pdfSignatureExpired => 'Expired Certificate';

  @override
  String get pdfCheckExternalCert => 'Check external certificate file';

  @override
  String get fullscreen => 'Fullscreen';

  @override
  String get exitFullscreen => 'Exit Fullscreen';

  @override
  String get lockRotation => 'Lock Rotation';

  @override
  String get unlockRotation => 'Unlock Rotation';

  @override
  String get rotationLocked => 'Screen rotation locked';

  @override
  String get rotationUnlocked => 'Auto-rotation restored';

  @override
  String get dwgMemoryLimitError =>
      'This DWG drawing requires more memory than available on this device. Please convert it to DXF on a PC or clean it with the PURGE command in CAD software.';

  @override
  String dwgConversionFailed(String error) {
    return 'Could not convert DWG file: $error';
  }

  @override
  String get structuralDesignerBim => 'Structural Model (BIM)';

  @override
  String get showBimOverlay => 'Show Structural BIM Elements';

  @override
  String get hideBimOverlay => 'Hide Structural BIM Elements';

  @override
  String get structuralDesigner => 'Structural Model';

  @override
  String get structural3dView => '3D Structure';

  @override
  String get snapEnabledTooltip => 'Snap: Enabled';

  @override
  String get snapDisabledTooltip => 'Snap: Disabled';

  @override
  String get orthoEnabledTooltip => 'Ortho: Enabled';

  @override
  String get orthoDisabledTooltip => 'Ortho: Disabled';

  @override
  String get undoAction => 'Undo';

  @override
  String traceReferenceLayer(String storey) {
    return 'Trace Reference: $storey';
  }

  @override
  String get toolNavigation => 'Navigation';

  @override
  String get toolColumn => 'Column';

  @override
  String get toolShearWall => 'Shear Wall';

  @override
  String get toolSlab => 'Slab';

  @override
  String get toolOpening => 'Opening';

  @override
  String get toolCantilevers => 'Cantilevers';

  @override
  String circularColumnPreset(int diameter) {
    return 'Ø$diameter circular';
  }

  @override
  String get rotate90 => 'Rotate 90°';

  @override
  String get wallThicknessLabel => 'Wall thickness: ';

  @override
  String get undoPoint => 'Undo point';

  @override
  String closeSlab(int count) {
    return 'Close ($count)';
  }

  @override
  String closeOpening(int count) {
    return 'Close ($count)';
  }

  @override
  String get storeyManagerTitle => 'Storey Manager (Levels & Layers)';

  @override
  String get traceReferenceTitle => 'Trace Reference (Ghost Underlay)';

  @override
  String get traceRefNone => 'Off';

  @override
  String get traceRefBelow => 'Storey Below';

  @override
  String get traceRefAbove => 'Storey Above';

  @override
  String storeyElevationSub(
    String elevation,
    String height,
    int columns,
    int walls,
  ) {
    return 'Z: +$elevation m • H: $height m • $columns cols, $walls walls';
  }

  @override
  String get changeHeightH => 'Change height H';

  @override
  String get deleteStorey => 'Delete storey';

  @override
  String get newStorey => 'New Storey';

  @override
  String get duplicateTypical => 'Duplicate Typical';

  @override
  String get storeyClearHeight => 'Storey clear height (m)';

  @override
  String get cantileverAnalysisTitle =>
      'Cantilever Analysis (Overhangs & Deflection)';

  @override
  String get totalCantilevers => 'Total cantilevers';

  @override
  String get cornerCantilevers => 'Corner 2-way';

  @override
  String get criticalZones => 'Critical zones';

  @override
  String get maxDeflection => 'Max. deflection';

  @override
  String get eurocodeStandardInfo =>
      'EN 1992-1-1 (EC2): Deflection limit flim = Lcant / 250. Concrete creep φ = 2.5 and facade load included.';

  @override
  String get noCantileversFound =>
      'No cantilever overhangs detected.\nAll slabs are fully supported by columns/walls.';

  @override
  String get propLengthL => 'Length L';

  @override
  String get propSlabH => 'Slab h';

  @override
  String deflectionFtot(String value) {
    return 'Deflection ftot: $value mm';
  }

  @override
  String deflectionLimitFlim(String value) {
    return 'Limit flim: $value mm';
  }

  @override
  String get structural3dTitle => '3D Structural Model';

  @override
  String get shadingModeTitle => 'Shading Mode';

  @override
  String get centerView => 'Center View';

  @override
  String get allStoreys => 'All Storeys';

  @override
  String get shadingWireframe => 'Wireframe';

  @override
  String get shadingSolid => 'Solid White';

  @override
  String get shadingShadedEdges => 'Shaded with Edges';

  @override
  String get shadingNormals => 'Surface Normals';

  @override
  String get snapEndpoint => 'Endpoint';

  @override
  String get snapMidpoint => 'Midpoint';

  @override
  String get snapOpeningEdge => 'Opening edge';

  @override
  String get snapOpeningCenter => 'Opening center';

  @override
  String get snapModuleStep => 'Module step';

  @override
  String get snapCenter => 'Center';

  @override
  String get snapQuadrant => 'Quadrant';

  @override
  String get snapApparentIntersection => 'Apparent intersection';

  @override
  String get snapNearest => 'Nearest';

  @override
  String get snapPerpendicular => 'Perpendicular';

  @override
  String get snapPoint => 'Point';

  @override
  String get snapOrtho => 'Ortho';

  @override
  String previewColumnTag(int width, int height) {
    return 'Column $width x $height cm';
  }

  @override
  String previewCircularColumnTag(int diameter) {
    return 'Column Ø$diameter cm';
  }

  @override
  String get previewWallStartTag => 'Shear Wall: start point';

  @override
  String get previewWallEndTag => 'Shear Wall: end point';

  @override
  String previewSlabVertexTag(int index) {
    return 'Slab: vertex $index';
  }

  @override
  String get cantileverTypeLinear => 'Linear cantilever (1-way)';

  @override
  String get cantileverTypeCorner => 'Double corner cantilever (2-way)';

  @override
  String get cantileverTypeTransfer =>
      'Transfer cantilever (column on overhang)';

  @override
  String get riskLevelSafe => 'Safe (Compliant)';

  @override
  String get riskLevelWarning => 'Warning (High deflection)';

  @override
  String get riskLevelCritical => 'Critical (Excessive deflection)';

  @override
  String storeyLevelName(int number, String elevation) {
    return 'Storey $number (Elev. +$elevation)';
  }

  @override
  String storeyTypicalName(int number, String source) {
    return 'Storey $number (Typical from $source)';
  }

  @override
  String get hardwareAcceleration => 'Hardware GPU Acceleration';

  @override
  String get gpuAccelerationActive => 'Hardware GPU Acceleration (Active)';

  @override
  String get gpuAccelerationInactive => 'Hardware GPU Acceleration (Off)';

  @override
  String get structuralFilterActive => 'Underlay Filter (On)';

  @override
  String get structuralFilterInactive => 'Underlay Filter (Off)';

  @override
  String get structuralFilterNoWallsFound =>
      'No specific wall or axis layers identified; showing full drawing';

  @override
  String get floatingColumnBadge => 'FLOATING';

  @override
  String alignedOffsetFlush(String offset) {
    return '$offset m (Flush)';
  }

  @override
  String get layersTabTitle => 'Layers';

  @override
  String get layersTabHint =>
      'Hold any drawing element to hide or isolate its layer';

  @override
  String get underlayFilterTitle => 'Underlay Filter';

  @override
  String get underlayFilterSubtitle =>
      'Customize which CAD layers are visible in underlay filter mode';

  @override
  String get underlayFilterAutoReset => 'Auto (Walls & Axes)';

  @override
  String get underlayFilterSelectAll => 'Select All';

  @override
  String get underlayFilterClearAll => 'Clear All';

  @override
  String get syncColumnsAcrossStoreys => 'Sync Column Numbers Across Storeys';

  @override
  String syncColumnsSuccess(int count) {
    return '$count columns synchronized across storeys';
  }

  @override
  String layerHiddenNotice(String layer) {
    return 'Layer \"$layer\" is now hidden';
  }

  @override
  String get filteringUnderlay => 'Applying underlay filter...';

  @override
  String get searchLayers => 'Search layers...';

  @override
  String get manageUnderlayFilter => 'Configure Filter';

  @override
  String get previewSlabCorner1Tag => 'Slab: pick 1st corner';

  @override
  String get previewSlabCorner2Tag => 'Slab: pick opposite corner';

  @override
  String cantileverExtrudeDepth(String depth) {
    return 'Cantilever: $depth m';
  }

  @override
  String get slabEdgeExtrudeTooltip => 'Drag midpoint to extrude cantilever';

  @override
  String slabParallelAligned(String distance) {
    return 'Aligned to line: $distance m';
  }

  @override
  String get slabPointByPointPrompt =>
      'Tap or hold with snap to place slab points';

  @override
  String get openingPointByPointPrompt => 'Tap point by point to draw opening';

  @override
  String get staircase2PointPrompt =>
      'Tap 1st corner, then drag or tap 2nd corner for staircase';

  @override
  String get cancelSlab => 'Cancel slab';

  @override
  String slabRectDimensions(String width, String height) {
    return 'Slab: $width x $height m';
  }

  @override
  String get moveElement => 'Move';

  @override
  String get rotateElement => 'Rotate 90°';

  @override
  String get mirrorElement => 'Mirror';

  @override
  String get columnDeleted => 'Column deleted';

  @override
  String selectedColumnTitle(String dimensions) {
    return 'Selected Column $dimensions';
  }

  @override
  String get dragToMoveTooltip => 'Hold and drag to move';

  @override
  String get slabCorrectionTitle => 'Slab Correction';

  @override
  String get slabOffsetLabel => 'Offset';

  @override
  String get slabRotateLabel => 'Rotation';

  @override
  String get slabPointsMerged => 'Points merged';

  @override
  String slabPointDeleted(int number) {
    return 'Point $number deleted';
  }

  @override
  String get slabVertexInserted => 'New vertex inserted at midpoint';

  @override
  String get slabMinPointsWarning => 'Slab must have at least 3 points';

  @override
  String get deleteSlab => 'Delete slab';

  @override
  String get slabDeleted => 'Slab deleted';

  @override
  String get editSlabAction => 'Edit Slab';

  @override
  String get selectedSlabTitle => 'Selected Slab';

  @override
  String get duplicateElement => 'Duplicate';

  @override
  String get flipSide => 'Flip Side';

  @override
  String selectedWallTitle(String dimensions) {
    return 'Selected Shear Wall $dimensions';
  }

  @override
  String get columnShapeLShape => 'L-Shape 50x50/25';

  @override
  String get toolBeam => 'Beam';

  @override
  String selectedBeamTitle(String dimensions) {
    return 'Selected Beam $dimensions';
  }

  @override
  String selectedOpeningTitle(String dimensions) {
    return 'Selected Opening $dimensions';
  }

  @override
  String get deleteVertex => 'Delete Vertex';

  @override
  String get beamPreset25x50 => '25x50';

  @override
  String get beamPreset25x60 => '25x60';

  @override
  String get beamPreset25x40 => '25x40';

  @override
  String get openingPresetShaft => 'Shaft 0.40x0.60';

  @override
  String get openingPresetStairs => 'Stairwell 2.40x4.50';

  @override
  String get openingPresetElevator => 'Elevator 1.80x2.00';

  @override
  String get openingPresetCustom => 'Custom Opening';

  @override
  String get deleteOpening => 'Delete Opening';

  @override
  String get toolGridAxis => 'Grid Axis';

  @override
  String selectedGridAxisTitle(String name) {
    return 'Grid Axis $name';
  }

  @override
  String get deleteGridAxis => 'Delete Axis';

  @override
  String get renameGridAxis => 'Rename';

  @override
  String get firstWallSidePrompt => 'Select first wall side';

  @override
  String get secondWallSidePrompt => 'Select opposite wall side';

  @override
  String get snapIntersection => 'Intersection';

  @override
  String get verticalCapacityTitle => 'Vertical Capacity (EC2)';

  @override
  String get verticalCapacitySubtitle =>
      'Column crushing, punching shear and slab deflection';

  @override
  String get columnCrushingTitle => 'Column Crushing';

  @override
  String get punchingShearTitle => 'Punching Shear';

  @override
  String get slabDeflectionTitle => 'Recommended Slab Thickness';

  @override
  String get foundationPressureTitle => 'Foundation Load';

  @override
  String get totalBaseLoad => 'Total Vertical Load';

  @override
  String get criticalColumns => 'Critical Columns';

  @override
  String get punchingRisks => 'Punching Risks';

  @override
  String get maxSpanLabel => 'Max Span';

  @override
  String get recommendedThicknessLabel => 'Recommended Thickness';

  @override
  String get axialUtilizationLabel => 'Axial Compression (EC2)';

  @override
  String get punchingStressLabel => 'Punching Shear Stress';

  @override
  String get statusSafe => 'Safe';

  @override
  String get statusWarning => 'Warning';

  @override
  String get statusCritical => 'Critical Overload';

  @override
  String get ec2FeasibilityButton => 'EC2 Capacity';

  @override
  String columnRequiredSection(String section) {
    return 'Requires min $section';
  }

  @override
  String storeyColumnLoad(String storey, String ned, String nrd, String ratio) {
    return '$storey: Ned = $ned kN / Nrd = $nrd kN ($ratio%)';
  }

  @override
  String get seismicAnalysisTitle => 'Preliminary seismic layout';

  @override
  String get seismicAnalysisSubtitle =>
      'Layout indicators — not EC8 compliance';

  @override
  String get centerOfMass => 'Center of Mass (CM)';

  @override
  String get centerOfRigidity => 'Center of Rigidity (CR)';

  @override
  String get seismicEccentricity => 'Seismic Eccentricity';

  @override
  String get torsionalSensitivity => 'Torsional Sensitivity';

  @override
  String get shearWallRatio => 'Shear Wall Ratio';

  @override
  String get floatingColumnsTitle => 'Transfer / Floating Columns';

  @override
  String get discontinuousWallsTitle => 'Discontinuous Shear Walls';

  @override
  String get softStoreyTitle => 'Soft Storey';

  @override
  String get beamSizingTitle => 'Beam Sizing';

  @override
  String get openingsProximityTitle => 'Slab Openings Proximity';

  @override
  String get ec8SeismicButton => 'EC8 Seismic';

  @override
  String beamDepthWarning(int depth) {
    return 'Recommended depth: min $depth cm';
  }

  @override
  String floatingColumnWarning(String name, String storey) {
    return 'Column $name on $storey is floating on the slab (no lower support)!';
  }

  @override
  String get architectCommandReview => 'Review. ✓ saves; X cancels.';

  @override
  String get architectCommandAim => 'Define the edit. X cancels.';

  @override
  String get applyAction => 'Apply';

  @override
  String get offsetAction => 'Offset';

  @override
  String get renameColumnTitle => 'Rename Column';

  @override
  String get renameBeamTitle => 'Rename Beam';

  @override
  String get designationLabel => 'Designation (e.g. C1, C2, W1)';

  @override
  String get keepBoth => 'Keep Both';

  @override
  String get deletePrevious => 'Delete Previous';

  @override
  String get offsetCreatedTitle => 'Offset Created';

  @override
  String deletePreviousAxisPrompt(String name) {
    return 'Do you want to delete the previous axis \"$name\"?';
  }

  @override
  String deletePreviousColumnPrompt(String name) {
    return 'Do you want to delete the previous column \"$name\"?';
  }

  @override
  String offsetWithDuplication(String item) {
    return 'Offset with duplication: $item';
  }

  @override
  String get distanceMeters => 'Distance (meters)';

  @override
  String get duplicationDirection => 'Duplication Direction:';

  @override
  String get directionLeft => 'Left';

  @override
  String get directionRight => 'Right';

  @override
  String get directionUp => 'Up';

  @override
  String get directionDown => 'Down';

  @override
  String get specifyDirectionByDrag =>
      'Specify direction by dragging on canvas';

  @override
  String dragForDirectionReleaseToOffset(String distance) {
    return 'Drag for direction • Release to offset ($distance m)';
  }

  @override
  String get columnDimensionsTitle => 'Column Dimensions';

  @override
  String get widthCm => 'Width (cm)';

  @override
  String get heightCm => 'Height (cm)';

  @override
  String get shapeRectangular => 'Rectangular';

  @override
  String get shapeCircular => 'Circular';

  @override
  String get shapeLShape => 'L-shaped';

  @override
  String get shearWallThicknessTitle => 'Shear Wall Thickness';

  @override
  String get thicknessCm => 'Thickness (cm)';

  @override
  String get beamDimensionsTitle => 'Beam Dimensions';

  @override
  String get widthBCm => 'Width b (cm)';

  @override
  String get depthHCm => 'Depth h (cm)';

  @override
  String get slabThicknessTitle => 'Slab Thickness';

  @override
  String get slabThicknessHCm => 'Thickness h (cm)';

  @override
  String get axisNameTitle => 'Grid Axis Name';

  @override
  String get axisNameLabel => 'Axis Name / Number (e.g. 1, A, 1-1)';

  @override
  String get shearWallTitle => 'Shear Wall';

  @override
  String get beamTitle => 'Beam';

  @override
  String get slabOpeningTitle => 'Slab Opening';

  @override
  String get openingShaftTitle => 'Shaft';

  @override
  String get openingStaircaseTitle => 'Staircase Opening';

  @override
  String get openingElevatorTitle => 'Elevator Shaft';

  @override
  String gridAxisTitle(String name) {
    return 'Axis \"$name\"';
  }

  @override
  String get structuralElevationLabel => 'S.L.';

  @override
  String get layersTooltip => 'CAD Underlay Layers';

  @override
  String get dimensionsEllipsis => 'Dimensions...';

  @override
  String get otherEllipsis => 'Other...';

  @override
  String get hiddenBeamLabel => 'hidden';

  @override
  String get shaftOpeningLabel => 'Shaft';

  @override
  String get elevatorOpeningLabel => 'Elevator';

  @override
  String get stairsOpeningLabel => 'Stairs';

  @override
  String get nameEllipsis => 'Name...';

  @override
  String get pointsAbbr => 'pts';

  @override
  String get previewOpeningCorner2Tag => 'Opening: pick opposite corner';

  @override
  String get cancelOpening => 'Cancel opening';

  @override
  String get seismicStatMaxEccentricity => 'Max. Ecc.';

  @override
  String get seismicStatTorsion => 'Torsion';

  @override
  String get seismicStatusHigh => 'HIGH';

  @override
  String get seismicStatusNormal => 'Normal';

  @override
  String get seismicStatFloatingColumns => 'Floating Cols';

  @override
  String get seismicStatShearWallsEc8 => 'Wall ratio*';

  @override
  String get seismicStatusDeficit => 'DEFICIT';

  @override
  String get seismicStatusOkCoverage => '≥1%*';

  @override
  String get seismicTabBalance => 'Balance (CM/CR)';

  @override
  String get seismicTabWalls => 'Walls (%)';

  @override
  String get seismicTabRegularity => 'Regularity';

  @override
  String get seismicTabBeamsOpenings => 'Beams/Openings';

  @override
  String get seismicNoStoreys => 'No storeys defined in the project.';

  @override
  String get seismicEccentricityTitle => 'Seismic Eccentricity';

  @override
  String get seismicTorsionSensitive => 'Torsionally Sensitive';

  @override
  String get seismicBalanced => 'Balanced';

  @override
  String get seismicEccentricityXLabel => 'Eccentricity X (ex)';

  @override
  String get seismicEccentricityYLabel => 'Eccentricity Y (ey)';

  @override
  String get seismicLimitEc8Label => 'Eccentricity reference';

  @override
  String get seismicTorsionStiffEccentric => 'Torsionally Stiff (e > 0.30·r)';

  @override
  String get seismicStatusEccentricShort => 'Eccentric';

  @override
  String get seismicTorsionalRadiiLabel => 'Torsional radii (rx, ry)';

  @override
  String get seismicMassRadiusLabel => 'Floor mass radius (ls)';

  @override
  String get seismicLimitEc8Formula => '≤ 0.30·r (EC8)';

  @override
  String get seismicShearWallCoverageTitle => 'Wall area ratio — heuristic';

  @override
  String get seismicOkMinCoverage => '≥1% reference';

  @override
  String get seismicDeficitMinCoverage => '<1% reference';

  @override
  String get seismicWallCoverageXLabel => 'X Coverage (ρ_wx):';

  @override
  String get seismicWallCoverageYLabel => 'Y Coverage (ρ_wy):';

  @override
  String seismicWallRecommendationText(String area) {
    return 'Application screening reference: 1.0% connected wall area in each direction relative to net floor area ($area m²). This is not a universal Eurocode 8 minimum or proof of seismic capacity.';
  }

  @override
  String get seismicFloatingColumnsTitle => 'Floating / Transfer Columns';

  @override
  String seismicCountFound(int count) {
    return '$count found';
  }

  @override
  String get seismicNoFloatingColumnsText =>
      'No floating columns detected. All columns transfer loads directly to lower supports.';

  @override
  String get seismicCriticalEc8FloatingText =>
      'CRITICAL FOR SEISMIC SAFETY (EC8 §4.2.3.3): Floating columns transfer high concentrated loads directly onto the slab!';

  @override
  String seismicFloatingColItem(String storey, String columns) {
    return '• $storey: Columns $columns are floating without lower column.';
  }

  @override
  String get seismicSoftStoreyTitle => 'Soft Storey Check';

  @override
  String get seismicDanger => 'DANGER';

  @override
  String get seismicNone => 'NONE';

  @override
  String get seismicSoftStoreyDangerText =>
      'Stiffness drop detected (> 30%) between adjacent storeys. This creates a risk of soft storey collapse mechanism during earthquakes.';

  @override
  String get seismicSoftStoreyOkText =>
      'Stiffness changes smoothly across storeys (no soft storeys detected).';

  @override
  String get seismicNoBeamsOrOpenings => 'No beams or slab openings defined.';

  @override
  String get seismicBeamSizingTitle =>
      'Preliminary beam sizing (h = L/10 - L/12):';

  @override
  String seismicSpanM(String span) {
    return 'Span L = $span m';
  }

  @override
  String get seismicOpeningsProximityTitle =>
      'Opening proximity — 0.70 m screening reference';

  @override
  String seismicRecFloatingCols(String names) {
    return 'Columns $names are FLOATING on the slab (no column underneath). This is a serious seismic vulnerability! ';
  }

  @override
  String seismicRecHighTorsion(String ecc, int pct) {
    return 'High torsional sensitivity: eccentricity $ecc m ($pct%). ';
  }

  @override
  String get seismicRecAddWallEast =>
      'Recommendation: add a shear wall in the eastern (right) part. ';

  @override
  String get seismicRecAddWallWest =>
      'Recommendation: add a shear wall in the western (left) part. ';

  @override
  String get seismicRecAddWallNorth =>
      'Recommendation: add a shear wall in the northern part. ';

  @override
  String get seismicRecAddWallSouth =>
      'Recommendation: add a shear wall in the southern part. ';

  @override
  String seismicRecDeficitBoth(String rx, String ry) {
    return 'Shear wall deficit in both directions (X: $rx%, Y: $ry% < 1.0%). Additional shear walls recommended. ';
  }

  @override
  String seismicRecDeficitX(String rx) {
    return 'Shear wall deficit in X ($rx% < 1.0%). Additional X-direction shear wall recommended. ';
  }

  @override
  String seismicRecDeficitY(String ry) {
    return 'Shear wall deficit in Y ($ry% < 1.0%). Additional Y-direction shear wall recommended. ';
  }

  @override
  String get seismicRecBalanced =>
      'No warning from the preliminary layout indicators. EC8 compliance has not been established. ';

  @override
  String seismicRecTorsionStiffEccentric(
    String rx,
    String ry,
    String ls,
    String ecc,
  ) {
    return 'Torsionally stiff layout (rx=$rx m, ry=$ry m ≥ ls=$ls m), but structural eccentricity ($ecc m) exceeds 0.30·r. Requires 3D spatial dynamic modal response spectrum analysis per Eurocode 8. ';
  }

  @override
  String seismicRecTorsionRegular(String rx, String ry, String ls) {
    return 'Regular in plan per EC8 §4.2.3.2 (rx=$rx m, ry=$ry m ≥ ls=$ls m, e ≤ 0.30·r). Excellent torsional balance. ';
  }

  @override
  String seismicRecTorsionFlexible(String rx, String ry, String ls) {
    return 'Torsionally flexible system per EC8 §4.2.3.2 (rx=$rx m, ry=$ry m < ls=$ls m). Insufficient perimeter torsional stiffness! Additional perimeter shear walls/columns recommended. ';
  }

  @override
  String get seismicRecSoftStoreyPrefix =>
      'WARNING: SOFT STOREY! Lateral stiffness of this storey is > 30% lower than the storey above. ';

  @override
  String seismicRecBeamDepthInsufficient(
    String span,
    int depth,
    int recW,
    int recH,
  ) {
    return 'For span L = $span m, depth $depth cm is insufficient. Recommended beam ${recW}x$recH cm.';
  }

  @override
  String seismicRecBeamWidthInsufficient(int width, int depth) {
    return 'Width $width cm is below seismic minimum (25 cm under EC8). Recommended 25x$depth cm.';
  }

  @override
  String seismicRecBeamSizingOk(int width, int depth, String span) {
    return 'Cross-section ${width}x$depth cm is adequately sized for span L = $span m.';
  }

  @override
  String seismicRecOpeningClose(String dist, String support) {
    return 'Clear distance between opening and $support: $dist m — below the 0.70 m screening reference. Punching shear and edge reinforcement require separate checks.';
  }

  @override
  String seismicRecOpeningSafe(String dist, String support) {
    return 'Clear distance between opening and $support: $dist m. Outside the 0.70 m screening band; punching shear has not been verified.';
  }

  @override
  String get seismicNoSlabBadge => 'No Slab Diaphragm';

  @override
  String get seismicNoSlabEccentricity => 'N/A (Slab required)';

  @override
  String get seismicRecNoSlabDiaphragm =>
      'No floor slab defined on this storey. In accordance with Eurocode 8 and structural dynamics, a floor slab over vertical elements is required to form a horizontal seismic diaphragm and compute Center of Mass (CM), Center of Rigidity (CR), and eccentricity.';

  @override
  String seismicRecDisconnectedWalls(String names) {
    return 'Shear wall(s) $names are located outside the slab boundary and do not connect to the horizontal diaphragm. They are excluded from CR and stiffness calculation.';
  }

  @override
  String seismicRecDisconnectedCols(String names) {
    return 'Column(s) $names are located outside the slab boundary and do not connect to the horizontal diaphragm.';
  }

  @override
  String seismicWallsOutsideSlabWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count walls outside slab (excluded from diaphragm)',
      one: '1 wall outside slab (excluded from diaphragm)',
    );
    return '$_temp0';
  }

  @override
  String get seismicNoSlabWallCoverage =>
      'Shear wall ratio cannot be computed without a floor slab diaphragm.';

  @override
  String get seismicPreliminaryBalanced => 'No layout warning';

  @override
  String get seismicRigidityUnavailable =>
      'Lateral layout cannot be evaluated: no usable connected supports, an unsupported section, or an ill-conditioned model. CR and eccentricity are unavailable.';

  @override
  String get verticalBasePressure => 'Base Pressure';

  @override
  String get verticalNoColumns => 'No columns defined in the project.';

  @override
  String get verticalPunchingCheckLabel => 'Punching Shear (EC2 §6.4):';

  @override
  String verticalRecSlabInsufficient(String span, int cur, int req) {
    return 'For span L = $span m, slab thickness $cur cm is insufficient. Minimum $req cm recommended.';
  }

  @override
  String verticalRecSlabBeamlessDeflection(String span, int cur, int req) {
    return 'For clear span L = $span m without beams, slab $cur cm will deflect excessively. Minimum $req cm or main beams 25x50 cm recommended.';
  }

  @override
  String verticalRecSlabSafe(int cur, String span) {
    return 'Slab thickness ($cur cm) is adequate for clear span L = $span m.';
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
    return 'Column $name in $storey cannot be ${curW}x$curH cm; must be at least $minSec to support $storeys storeys (Ned = $ned kN, capacity Nrd = $nrd kN).';
  }

  @override
  String verticalRecColWarning(
    String name,
    String storey,
    int util,
    String minSec,
  ) {
    return 'Column $name in $storey is near capacity ($util%). Upgrading to $minSec is recommended.';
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
    return 'Column $name (${curW}x$curH cm) in $storey safely carries $storeys storeys ($util%).';
  }

  @override
  String verticalRecPunchingRisk(
    String name,
    String ved,
    String vrdc,
    int slabH,
  ) {
    return 'Risk of slab punching at $name (v_Ed = $ved MPa > v_Rd,c = $vrdc MPa). Recommended: drop panel, slab $slabH cm or larger column.';
  }

  @override
  String verticalRecPunchingProtectedByBeams(String name) {
    return 'Column $name is protected from punching: slab loads are carried directly by framing beams.';
  }

  @override
  String verticalTabColumns(int count) {
    return 'Columns ($count)';
  }

  @override
  String verticalTabSlabs(int count) {
    return 'Slabs ($count)';
  }

  @override
  String get verticalTabFoundations => 'Foundations';

  @override
  String verticalStoreysCarried(
    String storey,
    int storeys,
    String storeysLabel,
    String area,
  ) {
    return '$storey • Carries $storeys $storeysLabel • Atrib = $area m²';
  }

  @override
  String get verticalStoreySingle => 'storey';

  @override
  String get verticalStoreyPlural => 'storeys';

  @override
  String get verticalAxialCompressionLabel => 'Axial Compression (EC2 §5.8):';

  @override
  String get verticalNoSlabs => 'No slabs defined in the project.';

  @override
  String verticalSlabStoreyTitle(String storey) {
    return 'Ceiling slab above $storey';
  }

  @override
  String get verticalSlabStatusOk => 'Normal';

  @override
  String get verticalSlabStatusEnlarge => 'Enlargement recommended';

  @override
  String get verticalSlabStatusUnknown => 'Undetermined';

  @override
  String get verticalClearSpanLmax => 'Clear span (Lmax)';

  @override
  String get verticalCurrentThicknessH => 'Current thickness (h)';

  @override
  String get verticalRequiredThicknessEc2 => 'Required (EC2 §7.4)';

  @override
  String get verticalFoundationsEvaluation => 'Foundation Load Assessment';

  @override
  String get verticalTotalBaseLoadNed =>
      'Total vertical load at foundation (Ned,base):';

  @override
  String get verticalFootprintArea => 'Footprint area (foundation):';

  @override
  String get verticalMeanBasePressure => 'Average soil base pressure (σ_base):';

  @override
  String verticalBasePressureSafeText(String pressure) {
    return 'Base pressure ($pressure kPa) is within standard limits for mat/strip foundations in moderate to good soils (R0 >= 200 kPa).';
  }

  @override
  String verticalBasePressureHighText(String pressure) {
    return 'Base pressure ($pressure kPa) is high. A full mat foundation or piling is recommended following a geotechnical report.';
  }

  @override
  String get toolMeasure => 'Measure';

  @override
  String get bimMeasureGestureHint =>
      'Drag to pan · Tap for a point · Hold for precision · Pinch to zoom';

  @override
  String get distanceCentimeters => 'Distance (cm)';

  @override
  String get loadStructuralModule => 'Load Structural Module';

  @override
  String get updatingLayers => 'Updating layers...';

  @override
  String get isolateStructuralLayers => 'Isolate Structural Layers';

  @override
  String get showAllLayers => 'Show All Layers';

  @override
  String get layersPreparationTitle => 'Prepare CAD Layers for BIM';

  @override
  String get layersPreparationSubtitle =>
      'Hide architectural clutter, text, and furniture for better clarity and performance.';

  @override
  String get exportBimModel => 'Export BiM Model';

  @override
  String get exportBimJson => 'BiM Project (JSON)';

  @override
  String get exportStructuralDxf => 'Structural AutoCAD (DXF)';

  @override
  String get exportSuccess => 'Model exported successfully';

  @override
  String exportFailed(String error) {
    return 'Failed to export model: $error';
  }

  @override
  String slabOverStorey(String storey) {
    return 'Slab over $storey';
  }

  @override
  String get shearWallSizePreset => '25×150 cm';

  @override
  String get shearWallSizePresetAlt => '25×120 cm';

  @override
  String get customWallDimensions => 'Custom Wall...';

  @override
  String measuredDistance(String meters, String cm) {
    return 'Distance: $meters m ($cm cm)';
  }

  @override
  String measuredDelta(String dx, String dy) {
    return 'ΔX = $dx m, ΔY = $dy m';
  }

  @override
  String get clearMeasurement => 'Clear';

  @override
  String get columnNamePrefix => 'C';

  @override
  String get shearWallNamePrefix => 'W';

  @override
  String slabSectionElevationMarker(String elevation) {
    return 'T.O.C. $elevation';
  }

  @override
  String slabThicknessLabel(String thickness) {
    return 'd = $thickness cm';
  }

  @override
  String get autoDetectWallsAndAxes => 'Auto-Detect Walls & Axes';

  @override
  String autoDetectWallsPrompt(String thickness, String unit, String layer) {
    return 'Detected walls ($thickness $unit) in \"$layer\". Isolate walls and generate centerline axes?';
  }

  @override
  String get isolateWallsAndGenerateAxes => 'Isolate Walls & Generate Axes';

  @override
  String wallsAndAxesGeneratedSuccess(
    int axesCount,
    int wallsCount,
    String unit,
  ) {
    return 'Generated $axesCount axes and isolated $wallsCount wall contours ($unit)';
  }

  @override
  String get noWallsDetected =>
      'No standard wall pairs (20-30 cm) detected in drawing';

  @override
  String wallCandidatesFound(int pairCount, String length) {
    return 'Found $pairCount wall pairs ($length m)';
  }

  @override
  String get autoDetectWallsSubtitle =>
      'Find 20-30 cm walls, isolate contours into WALLS_250 and draw grid axes.';

  @override
  String get stripFootingFoundation => 'Strip Foundations (±0.00)';

  @override
  String get matFoundation => 'Mat Foundation (±0.00)';

  @override
  String foundationFootingLabel(int width) {
    return 'Foundation • b = $width cm';
  }

  @override
  String overheadSlabLabel(String elev) {
    return 'Overhead Slab (+$elev m)';
  }

  @override
  String get bimProjects => 'BiM Projects';

  @override
  String get bimProjectsSubtitle => 'Structural models & multi-storey drawings';

  @override
  String get bimProjectLibraryTitle => 'BiM Projects Library';

  @override
  String get bimProjectNew => 'New BiM Project';

  @override
  String get bimProjectName => 'Project Name';

  @override
  String get bimProjectNameHint => 'e.g. Residential Building Flora';

  @override
  String get bimProjectLocation => 'Location / City';

  @override
  String get bimProjectLocationHint => 'e.g. Sofia, Bulgaria';

  @override
  String get bimProjectStoreysSection => 'Storeys & Underlays';

  @override
  String get bimProjectAddUnderlay => 'Add Underlay';

  @override
  String get bimProjectReplaceUnderlay => 'Replace Underlay';

  @override
  String get bimProjectNoUnderlay => 'No underlay attached';

  @override
  String get bimProjectUnderlayFormatError =>
      'Please select a valid .dxf, .dwg or .kcad CAD drawing file.';

  @override
  String get bimProjectElevation => 'Elevation (m)';

  @override
  String get bimProjectHeight => 'Height (m)';

  @override
  String get bimProjectStoreyName => 'Storey Name';

  @override
  String get bimProjectQuickSetup => 'Quick Storey Setup';

  @override
  String get bimProjectBasementCount => 'Basements';

  @override
  String get bimProjectAboveGroundCount => 'Above ground';

  @override
  String get bimProjectFloorHeight => 'Storey height (m)';

  @override
  String get bimProjectGenerateStoreys => 'Generate Storeys';

  @override
  String get bimProjectAddStorey => 'Add Storey';

  @override
  String get bimProjectDeleteStorey => 'Delete Storey';

  @override
  String get bimProjectCreateButton => 'Create Project';

  @override
  String get bimProjectStatusAlignment => 'Awaiting Alignment';

  @override
  String get bimProjectStatusReady => 'Aligned • BiM Ready';

  @override
  String bimProjectStoreysCount(int count) {
    return '$count storeys';
  }

  @override
  String get bimProjectOpen => 'Open Model';

  @override
  String get bimProjectAlignStoreys => 'Align Drawings';

  @override
  String get bimProjectDeleteConfirmTitle => 'Delete Project?';

  @override
  String bimProjectDeleteConfirmMessage(String name) {
    return 'Are you sure you want to delete \"$name\"? All structural elements and drawings will be deleted.';
  }

  @override
  String get bimProjectRename => 'Rename';

  @override
  String get bimAlignmentTitle => 'Drawing Alignment';

  @override
  String get bimAlignmentInstructions =>
      'Tap and hold to place a common control point (e.g. intersection of axes 1 and A) on each storey underlay.';

  @override
  String bimAlignmentControlPointSet(String x, String y) {
    return 'Control point set at ($x, $y)';
  }

  @override
  String get bimAlignmentControlPointMissing => 'Control point required';

  @override
  String get bimAlignmentOnionSkin => 'Ghost lower storey';

  @override
  String get bimAlignmentReadyButton => 'Ready • Start BiM';

  @override
  String get bimAlignmentConfirmTitle => 'Confirm Alignment & Start BiM';

  @override
  String get bimAlignmentConfirmMessage =>
      'All control points are placed. The BiM module will now align the storeys, detect walls and generate grid axes. Proceed?';

  @override
  String get bimProjectExportStoreyDxf => 'Export Storey Drawing (DXF)';

  @override
  String get bimProjectExportStoreyDxfSubtitle =>
      'Original coordinates with visible & structural layers';

  @override
  String get bimProjectExportAllZip => 'Export Project Package (ZIP)';

  @override
  String get bimProjectExportAllZipSubtitle =>
      'All storey drawings + structural BiM model';

  @override
  String bimProjectExportSuccess(String filename) {
    return 'Exported successfully: $filename';
  }

  @override
  String get bimProjectNoProjects =>
      'No BiM projects yet. Tap \'+\' to create your first structural project.';

  @override
  String get bimProjectManageStoreys => 'Manage Storeys & Underlays';

  @override
  String bimProjectBasement(int num) {
    return 'Basement $num';
  }

  @override
  String get bimProjectGroundFloor => 'Ground Floor';

  @override
  String bimProjectFloor(int num) {
    return 'Floor $num';
  }

  @override
  String get bimProjectSaving => 'Saving BiM project...';

  @override
  String get bimProjectUnderlayAttached => 'Underlay attached';

  @override
  String get bimProjectAlignFirstPrompt =>
      'Please align all storeys before entering the BiM designer.';

  @override
  String get bimProjectLoading => 'Loading BiM project and underlays...';

  @override
  String get cadThemeDarkCad => 'CAD Dark';

  @override
  String get cadThemePaperWhite => 'Paper White';

  @override
  String get noSlabLayerDetectedOrEmpty =>
      'No slab layer found or layer is empty';

  @override
  String slabLayerAddedToFilter(String layer) {
    return 'Slab layer \"$layer\" added to structural filter';
  }

  @override
  String get deleteOpeningPoint => 'Delete Point';

  @override
  String get openingPointsMerged => 'Opening points merged';

  @override
  String get finePositionTitle => 'Position & Nudge';

  @override
  String nudgeStepLabel(String step) {
    return 'Step: $step';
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
    return 'Clear: $distance m';
  }

  @override
  String axialDistanceDimension(String distance) {
    return 'Axis: $distance m';
  }

  @override
  String get flushFaceAligned => 'Flush Face';

  @override
  String get refLineCenter => 'Ref: Center';

  @override
  String get refLineLeft => 'Ref: Left Face';

  @override
  String get refLineRight => 'Ref: Right Face';

  @override
  String get refLineTitle => 'Reference Line';

  @override
  String get snapToNearest => 'Snap to nearest';

  @override
  String get alignLeftFace => 'Flush Left';

  @override
  String get alignRightFace => 'Flush Right';

  @override
  String get alignTopFace => 'Flush Top';

  @override
  String get alignBottomFace => 'Flush Bottom';

  @override
  String shearWallRefLineChanged(String line) {
    return 'Reference line: $line';
  }

  @override
  String get axisLockAuto => 'Auto';

  @override
  String get axisLockX => '↔ Lock X';

  @override
  String get axisLockY => '↕ Lock Y';

  @override
  String get axisLockTitle => 'Axis Constraint';

  @override
  String get equalSpacing => 'Equal Spacing';

  @override
  String equalSpacingDimension(String distance) {
    return '$distance = $distance m';
  }

  @override
  String get clearDistanceToNeighbors => 'Clear Distance to Neighbors';

  @override
  String clearDistanceLeft(String name, String dist) {
    return 'To $name (Left): $dist m';
  }

  @override
  String clearDistanceRight(String name, String dist) {
    return 'To $name (Right): $dist m';
  }

  @override
  String clearDistanceTop(String name, String dist) {
    return 'To $name (Top): $dist m';
  }

  @override
  String clearDistanceBottom(String name, String dist) {
    return 'To $name (Bottom): $dist m';
  }

  @override
  String get setClearDistanceAction => 'Clear Distance';

  @override
  String get targetClearDistanceLabel => 'Desired clear distance (m)';

  @override
  String get applyClearDistance => 'Apply';

  @override
  String get noNeighborsFound => 'No adjacent elements along axes';

  @override
  String get precisionMoveActive => 'Positioning active';

  @override
  String get confirmMove => 'Confirm';

  @override
  String get cancelMove => 'Cancel';

  @override
  String get bimProjectEditElevation => 'Edit elevation';

  @override
  String get bimProjectSortStoreys => 'Sort by elevation';

  @override
  String get bimProjectElevationHelper => 'e.g. +2.85, 0.00, -3.20';

  @override
  String get bimProjectInvalidElevation => 'Enter a valid elevation in metres.';

  @override
  String get bimProjectDuplicateElevation =>
      'A storey already has this elevation.';

  @override
  String get bimProjectConvertingUnderlay => 'Converting underlay…';

  @override
  String get bimProjectDetectingWallsAndSlabs => 'Detecting walls and slabs…';

  @override
  String get bimProjectKcadReady => 'KCAD ready';

  @override
  String get bimProjectConversionFailed => 'Underlay conversion failed';

  @override
  String get bimProjectReprocessUnderlay => 'Reprocess underlay';

  @override
  String bimSlabLoggiaCount(int count) {
    return 'Of these, loggia proposals: $count.';
  }

  @override
  String bimSlabProjectionCount(int count) {
    return 'External areas for review (cyan): $count. Type and level are not confirmed.';
  }

  @override
  String get bimSlabPreviewTitle => 'Slab contour proposals';

  @override
  String get bimSlabPreviewMissing =>
      'No contour analysis is saved. Use Reprocess underlay to run it.';

  @override
  String bimSlabPreviewCount(int count) {
    return 'Proposed contours: $count';
  }

  @override
  String get bimSlabPreviewExplanation =>
      'Orange contours are approximate proposals. Red connections are assumed openings requiring review; they may appear even when no contour was obtained. Enable the structural filter to see them. A proposal may cover only part of the building. Courtyards, shafts and stair openings are not classified. Check the level and concrete edge. No structural slab has been created.';

  @override
  String bimSlabPreviewRegions(int regions, int unresolved, int gaps) {
    return 'Analysed regions: $regions; without contours: $unresolved; assumed connections: $gaps.';
  }

  @override
  String bimSlabPreviewSkipped(int count) {
    return 'Regions not processed due to the work limit: $count.';
  }

  @override
  String get bimSlabPreviewEmpty =>
      'No reliable closed contour was obtained. Possible causes include open wall gaps, missing walls, ambiguous connections, very small enclosed areas or drawing extents too large for the current resolution.';

  @override
  String get cadLayersTitle => 'CAD Layers';

  @override
  String cadLayersVisibleCount(int visible, int total) {
    return '$visible of $total layers visible';
  }

  @override
  String get cadLayersShowAll => 'Show All';

  @override
  String get cadLayersHideAll => 'Hide All';

  @override
  String get cadLayersLineweightForAll => 'Lineweight for all:';

  @override
  String get cadLayersSelectForAll => 'Select for all...';

  @override
  String get cadLayersUnnamed => 'Unnamed Layer';

  @override
  String cadLayersObjectCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count objects',
      one: '1 object',
    );
    return '$_temp0';
  }

  @override
  String get cadLayersFrozen => 'Frozen';

  @override
  String get cadLayersLineweight => 'Lineweight:';

  @override
  String get cadLayersOriginal => 'Original';

  @override
  String cadLayersOriginalWithMm(String mm) {
    return 'Original ($mm mm)';
  }

  @override
  String cadLayersMm(String mm) {
    return '$mm mm';
  }

  @override
  String get bimGenerateSlabs => 'Generate initial slabs';

  @override
  String get bimSlabsAlreadyGenerated =>
      'This storey already has generated slabs. Edit them directly; generation will not overwrite your changes.';

  @override
  String get bimSlabSeedsEmpty =>
      'No valid slab contours are available. Process the underlay first.';

  @override
  String bimSlabSeedsReview(int count, int skipped, String thickness) {
    return 'Create $count editable slabs on this storey; skipped: $skipped. Thickness: $thickness cm, from the current slab setting.\n\nEdges snap only at distances below 2 cm. These are initial proposals: review the contour, openings, levels and thickness before using them in the structural scheme.';
  }

  @override
  String get seismicNotEvaluated => 'Not evaluated';

  @override
  String get seismicModelAssumptions =>
      'Preliminary layout only: rigid diaphragm, common material/restraint factors and simplified weights. Cracking, core coupling, accidental torsion and 3D response are not verified.';

  @override
  String get seismicOpeningNotEvaluated =>
      'No support or valid opening geometry is available; proximity is not evaluated.';

  @override
  String seismicConnectionReview(String names) {
    return 'Unverified slab connection: $names. Partial contact or invalid/overly complex geometry requires review; stiffness and eccentricity are not evaluated.';
  }

  @override
  String get seismicInvalidSlabGeometry =>
      'Not evaluated: invalid slab or opening contour. Check self-intersections, openings outside the slab and touching/overlapping openings.';

  @override
  String get seismicOverlappingSlabs =>
      'Not evaluated: slabs overlap. Resolve geometry and loads to avoid counting mass twice.';

  @override
  String seismicSeparateRegions(int count) {
    return 'Detected $count disconnected slab regions. A shared centre of rigidity and eccentricity are not evaluated; separate diaphragms or a connection model are required.';
  }

  @override
  String get seismicSlabGeometryLimit =>
      'Not evaluated: slab geometry exceeds the preliminary check\'s capacity. A separate geometry review is required.';

  @override
  String seismicRegionTitle(int index, int columns, int walls) {
    return 'Region $index · columns: $columns, walls: $walls';
  }

  @override
  String seismicRegionSharedSupport(String names) {
    return 'Not evaluated: shared or uncertain support assignment: $names. A coupling model is required.';
  }

  @override
  String get seismicRegionScope =>
      'Isolated preliminary region models with existing slab weights and project surface loads. Coupling, beams between regions and vertical continuity are not evaluated.';

  @override
  String get seismicLoadsTitle => 'Seismic mass loads';

  @override
  String get seismicLoadsScope =>
      'Preliminary seismic model only. Self-weight 25 × h is added separately; exclude it from the permanent load. When disabled: project G/Q and participation 0.3. Participation is specified by the engineer, not selected automatically from Eurocodes. Vertical and cantilever checks retain their own loads.';

  @override
  String get seismicLoadPermanent => 'Additional permanent load G';

  @override
  String get seismicLoadVariable => 'Imposed load Q';

  @override
  String get seismicLoadParticipation => 'Q participation in mass (0–1)';

  @override
  String get seismicLoadOverride => 'Separate values for this slab';

  @override
  String seismicLoadSlab(int index) {
    return 'Slab $index';
  }

  @override
  String get seismicInvalidMassLoads =>
      'Not evaluated: check loads and thickness. G and Q must be finite nonnegative values, Q participation must be between 0 and 1, and thickness must be positive.';

  @override
  String get seismicWallContinuityTitle => 'Wall vertical continuity';

  @override
  String get seismicWallContinuityScope =>
      'Footprint overlap with parallel walls on the preceding project storey. Below 100% requires review for offsets, shortening or interruption. This is not a capacity check; transfer onto beams/columns and foundations are not evaluated.';

  @override
  String seismicWallContinuityItem(
    String storey,
    String wall,
    String coverage,
  ) {
    return '$storey · $wall: overlap $coverage';
  }

  @override
  String get seismicElevationAmbiguous =>
      'Vertical checks are not evaluated: duplicate or invalid elevations. Review storey levels.';

  @override
  String get seismicDirectionalScope =>
      'Preliminary stiffness ratio to the upper storey along X/Y. Below 0.70 flags review, not a code verdict. Only uniquely matched single regions are compared.';

  @override
  String get seismicRegionTrackingTitle => 'Regions across storeys';

  @override
  String get seismicLinkUnique => 'unique overlap';

  @override
  String get seismicLinkBranching => 'split/merge — review';

  @override
  String get seismicLinkAbsent => 'no overlap — review';

  @override
  String seismicRegionTrackingItem(
    String storey,
    int region,
    String lower,
    String matches,
    String coverage,
    String status,
  ) {
    return '$storey, region $region → $lower, regions $matches: $coverage; $status. Geometric link, not a verified load path.';
  }

  @override
  String get ceilingSlabTitle => 'Ceiling slab above the storey';

  @override
  String ceilingSlabContext(String level) {
    return 'Storey $level · ceiling slab above this storey';
  }

  @override
  String get ceilingExplicitLevel => 'Set concrete top elevation';

  @override
  String get ceilingConcreteTop => 'Top of concrete';

  @override
  String ceilingSlabLevels(String top, String bottom) {
    return 'Top $top m · soffit $bottom m';
  }

  @override
  String get ceilingSlabLevelHint =>
      'The slab and openings are above the active storey. Concrete top: next level minus finish; at the top storey: level plus height minus finish. An explicit elevation refers to concrete.';

  @override
  String get ceilingSlabInvalid =>
      'Enter a positive thickness and an elevation placing the slab above this storey and no higher than the next level.';

  @override
  String get overheadSlabTag => 'Overhead slab (ceiling)';

  @override
  String get slabEdgeOffset => 'Offset edge';

  @override
  String get slabEdgeNumber => 'Edge';

  @override
  String get slabEdgeDistance => 'Offset (cm)';

  @override
  String get slabEdgeHint =>
      'Positive: outward. Negative: inward. A shared edge also moves in the adjacent slab.';

  @override
  String get slabEdgeInvalid =>
      'This correction creates an invalid outline or affects a partially shared edge. Split the shared boundary into matching edges.';

  @override
  String get cleanSlabContour => 'Clean contour';

  @override
  String get cleanSlabContourTooltip =>
      'Remove redundant collinear points and repair artifacts';

  @override
  String slabContourCleaned(int count) {
    return 'Slab contour cleaned ($count redundant points removed)';
  }

  @override
  String get slabContourAlreadyClean =>
      'Slab contour is already clean and optimal';

  @override
  String get openingNoSlab => 'Create the ceiling slab first.';

  @override
  String get openingInvalidPlacement =>
      'The entire opening must lie inside one slab without touching its outline or another opening.';

  @override
  String get openingAmbiguousOwner =>
      'More than one slab contains this opening. Resolve the slab overlap.';

  @override
  String get openingMissing => 'The selected opening no longer exists.';

  @override
  String get schemeReadinessTitle => 'Check before generation';

  @override
  String get schemeGeometryReady =>
      'Slabs and staircase are geometrically ready.';

  @override
  String get schemeReadinessHint =>
      'This checks the input objects. It does not generate columns or shear walls and is not a structural assessment.';

  @override
  String get schemeEditing => 'Finish the current slab edit.';

  @override
  String get schemeMissingStairs =>
      'Place a Staircase opening in the ceiling slab. An elevator is optional.';

  @override
  String get schemeAmbiguousLevels =>
      'The storey or slab ownership is ambiguous. Check duplicate elevations and identifiers.';

  @override
  String get schemeInvalidLevel =>
      'Check the ceiling elevation and thickness: its soffit must be above the working storey base.';

  @override
  String get schemeInvalidGeometry =>
      'A slab or opening is invalid. Check self-intersections, boundaries and overlapping openings.';

  @override
  String get schemeOverlappingSlabs =>
      'Slabs overlap. Correct their outlines before generation.';

  @override
  String get schemeComputationLimit =>
      'These outlines exceed the check\'s complexity limit. Simplify them.';

  @override
  String get schemeCeilingLabel => 'Slab';

  @override
  String get schemeRegionsLabel => 'Separate regions';

  @override
  String get schemeGenerate => 'Suggest columns and shear walls';

  @override
  String get schemePreview => 'Initial structural layout';

  @override
  String get schemeVariantCore => 'Variant 1 · near the staircase';

  @override
  String get schemeVariantLong => 'Variant 2 · along long walls';

  @override
  String get schemeMinSpacing => 'Minimum column spacing (m)';

  @override
  String get schemeTargetSpacing => 'Target spacing (m)';

  @override
  String get schemeRebuild => 'Next variant';

  @override
  String get schemeConfirm =>
      'I confirm the displayed slab outlines and openings';

  @override
  String get schemeAccept => 'Accept proposal';

  @override
  String get schemeNoWalls =>
      'No solid wall runs detected. Grid axes alone do not authorize columns inside rooms.';

  @override
  String get schemeNoCandidates =>
      'No suitable free positions. Existing elements are preserved.';

  @override
  String get schemeLimits =>
      'The preliminary layout limit was reached. Review the remaining areas manually.';

  @override
  String get schemePreliminary =>
      'Automatic sizes use available wall space and preliminary axial/punching checks. Selected sections are starting sizes when adaptation is enabled. Confirm dimensions, load paths and reinforcement with a structural model.';

  @override
  String get schemeLegend =>
      'Grey: existing · Blue: slabs · Green: new columns · Orange: new walls · Red: openings';

  @override
  String get schemeUnresolved =>
      'Regions without walls in both principal directions';

  @override
  String get schemeRejected => 'Rejected candidates';

  @override
  String get schemeReport => 'Detailed assessment';

  @override
  String get schemeInvalidOptions =>
      'Enter positive sizes and spacing. Target spacing must be at least the minimum; maximum wall length must be at least the starting length.';

  @override
  String get schemeStale =>
      'The project changed. Open a new preview before accepting.';

  @override
  String get schemeComparison => 'Before → after';

  @override
  String get schemeFresh =>
      'Only new objects are accepted. Manual elements and accepted edits are preserved.';

  @override
  String get schemePairedWalls => 'Prefer distributed walls in both directions';

  @override
  String get schemeGenerousDensity => 'Additional support density (optional)';

  @override
  String get toggleGroundFoundations => 'Show foundations (±0.00)';

  @override
  String get schemeVariant => 'Variant';

  @override
  String get schemeNoAlternative =>
      'No distinct alternative found in this search. Change spacing or try again.';

  @override
  String get schemeCoverage =>
      'Red samples: distance exceeds half the target spacing / greatest support distance';

  @override
  String get schemeEurocodeScope =>
      'Preliminary geometric screening. Support distance is not a calculated span or deflection. EC2 verification requires a structural model, loads, materials and reinforcement; the EC8 report contains preliminary indicators only.';

  @override
  String get schemeSpanUnknown => 'Support span is undetermined';

  @override
  String get schemeSupportSpan => 'Critical support spacing (preliminary)';

  @override
  String get schemeOpeningFallback =>
      'Purple: fallback columns in door/window openings — review opening';

  @override
  String get schemeAdaptiveSizes =>
      'Adapt sections to walls and preliminary checks';

  @override
  String get schemeWallDensity =>
      'Connected wall area / net floor area (1% reference)';

  @override
  String get schemeWallDeficit =>
      'Remaining wall area deficit — placement constraints';

  @override
  String get schemeResizedColumns => 'Columns with adapted sections';

  @override
  String get schemeSizingReview =>
      'Column sections need review: load or punching check remains above the preliminary target';

  @override
  String get schemePlacementReasons => 'Rejected positions';

  @override
  String get schemeWallConstraint => 'wall fit';

  @override
  String get schemeSlabConstraint => 'slab / hole';

  @override
  String get schemeSpacingConstraint => 'spacing / collision';

  @override
  String get schemeMaxWallLength => 'Max new wall length (m)';

  @override
  String get schemeWallSections => 'Walls — thickness × length';

  @override
  String schemeContinueLower(String level) {
    return 'Continue the scheme from level $level, preserving positions and sections. Unresolved spans and wall deficits require revision of the lower scheme.';
  }

  @override
  String get schemeContinuityReview =>
      'Some manual supports do not match the lower scheme. Review vertical continuity.';

  @override
  String schemeBlockedContinuations(int count) {
    return 'Supports that cannot be continued: $count. Red points mark positions requiring review.';
  }

  @override
  String spanFeedbackCount(int count) {
    return 'Spacing problems: $count';
  }

  @override
  String get spanFeedbackScope => 'Preliminary · assigned slab thickness';

  @override
  String spanFeedbackUnknown(int count) {
    return 'Links without valid slab thickness: $count';
  }

  @override
  String get bimClearStructure => 'Clear structure — all storeys';

  @override
  String bimClearStructureConfirm(int count) {
    return 'Delete $count columns and shear walls across all storeys. Slabs, beams and axes remain. You can undo this action.';
  }

  @override
  String bimDeleteStoreyConfirm(String level) {
    return 'Delete storey $level and its structural elements?';
  }

  @override
  String bimUnderlayReviewNeeded(String levels) {
    return 'Underlay data changed at $levels. Review the preserved structural elements and openings.';
  }

  @override
  String bimFloorSlabReference(String level, String owner) {
    return 'Floor slab at $level — ceiling of storey $owner';
  }

  @override
  String get bimEditFloorSlab => 'Edit floor slab';

  @override
  String schemeSearchSummary(int layouts, int changes, int evaluations) {
    return 'Compared layouts: $layouts · accepted changes: $changes · evaluations: $evaluations';
  }

  @override
  String schemeFieldSummary(int count, int review) {
    return 'Closed fields: $count · for review: $review';
  }

  @override
  String get schemeUnresolvedFieldArea =>
      'Area with undetermined field support';

  @override
  String get schemeOpeningSupportReview =>
      'Support around openings: points for review';

  @override
  String get schemeBoundarySupportReview =>
      'Cantilever or undetermined edge support';

  @override
  String get schemeContinuityIssues => 'Vertical continuity issues';

  @override
  String get schemeConcreteVolume => 'Support concrete volume';

  @override
  String get schemeBalanceIndex =>
      'Preliminary torsion index (lower is better)';

  @override
  String get schemeNoWallConstraint => 'No suitable wall';

  @override
  String get schemeCollisionConstraint => 'Section collision';

  @override
  String get schemeColumnSpacingConstraint => 'Column spacing';

  @override
  String get schemeWallSpacingConstraint => 'Wall spacing';

  @override
  String get schemeBudgetConstraint => 'Placement budget';

  @override
  String get schemeLimitInput => 'Input size limit';

  @override
  String get schemeLimitSampling => 'Sampling limit';

  @override
  String get schemeLimitJunctions => 'Wall junction limit';

  @override
  String get schemeLimitElements => 'Support count limit';

  @override
  String get schemeLimitFields => 'Field topology limit';

  @override
  String get schemeLimitOptimization =>
      'Local search budget reached; optimality is not established';

  @override
  String get schemeStageCore => 'Core';

  @override
  String get schemeStageWalls => 'Distributed walls';

  @override
  String get schemeStageColumns => 'Column nodes';

  @override
  String get schemeStageCoverage => 'Coverage';

  @override
  String get schemeStageRepair => 'Span repair';

  @override
  String get schemeStageOpenings => 'Architectural opening review';

  @override
  String get schemePunchingGeometryReview =>
      'Punching support geometry or beam load transfer needs review';

  @override
  String get schemeInteriorColumn => 'Interior column';

  @override
  String get schemeEdgeColumn => 'Edge column';

  @override
  String get schemeCornerColumn => 'Corner column';

  @override
  String get schemeUnknownColumnPosition => 'Undetermined column position';

  @override
  String get schemeSearchNoImprovement =>
      'The search retained the best assessed seed';

  @override
  String get schemeMinWallSpacing => 'Minimum parallel wall spacing (m)';

  @override
  String get schemeUnavailableChecks => 'Undetermined checks';

  @override
  String get schemeSeedDensityConstraint => 'Skipped in the sparse seed';

  @override
  String get floorSlabTitle => 'Floor slab at this level';

  @override
  String floorSlabContext(String level) {
    return 'Floor of level $level · edit on its own plan';
  }

  @override
  String get floorSlabLevelHint =>
      'The slab belongs to this level and is shown as the ceiling on the immediately lower level.';

  @override
  String bimCeilingSlabReference(String owner) {
    return 'Ceiling slab · floor of level $owner';
  }

  @override
  String gridAxisSourceLevels(String levels) {
    return 'Levels: $levels';
  }

  @override
  String get staircaseSetupTitle => 'Staircases across levels';

  @override
  String get staircaseSetupHint =>
      'Set the start and final arrival level of each staircase. Outline circulation space on every level and the actual opening on arrival floors. The starting floor and the roof may remain solid.';

  @override
  String get staircaseNoStairs => 'This building has no staircases';

  @override
  String get staircaseAdd => 'Add staircase';

  @override
  String get staircaseStart => 'Start level';

  @override
  String get staircaseEnd => 'Final arrival level';

  @override
  String get staircaseZone => 'Circulation zone';

  @override
  String get staircaseZoneHint =>
      'Outline flights, landings and passage space. This polygon reserves space for stairs and does not cut the slab. Close the polygon to save.';

  @override
  String get staircaseDrawZone => 'Outline zone';

  @override
  String get staircaseDrawOpening => 'Outline floor opening';

  @override
  String get staircaseDetect => 'Find stair geometry';

  @override
  String get staircaseReviewMissing =>
      'Review staircase levels before generating supports.';

  @override
  String get staircaseScopeMissing =>
      'Check the start and final arrival levels.';

  @override
  String get staircaseZoneMissing => 'Missing or invalid circulation zone';

  @override
  String get staircaseOpeningMissing =>
      'Missing matching staircase opening in the arrival floor';

  @override
  String get staircaseOpeningReady => 'Floor opening found';

  @override
  String get staircaseZoneReady => 'Zone outlined';

  @override
  String get staircaseDetectionTitle => 'Stair geometry proposals';

  @override
  String get staircaseDetectionHint =>
      'Repeated strokes suggest flights, but do not establish the exact slab opening. Review the geometry and outline the opening on its arrival floor.';

  @override
  String get staircaseDetectionEmpty =>
      'No reliable repeated tread pattern found. Outline the zone manually or inspect the floor below.';

  @override
  String get staircaseUseZone => 'Use as circulation zone';

  @override
  String get staircaseDetectionPartial =>
      'Flight candidate; landing and passage space need review';

  @override
  String get staircaseLimit =>
      'Drawing is too large for a complete geometry search. Use manual outlining.';

  @override
  String get staircaseInvalidZone =>
      'The circulation polygon is invalid. Correct its points.';

  @override
  String get staircaseWinder => 'Winder flight';

  @override
  String staircaseEvidenceFromLevel(String level) {
    return 'Flight evidence from $level; review against this floor.';
  }

  @override
  String get staircaseSupportConflict =>
      'Existing supports overlap the staircase zone. Reposition them or correct the zone.';

  @override
  String staircaseCloseZone(int count) {
    return 'Save zone ($count points)';
  }

  @override
  String get staircaseUseOpening => 'Review opening contour';

  @override
  String staircaseArms(int count) {
    return '$count flights';
  }

  @override
  String get architectStudio => 'Architect Studio';

  @override
  String get architectStudioSubtitle =>
      '3D Conceptual design, walls, doors & storeys';

  @override
  String get architectNewProject => 'New Project';

  @override
  String get architectProjectName => 'Project Name';

  @override
  String get architectProjectNameHint => 'e.g. Modern Villa Alpha';

  @override
  String get architectUnits => 'Units';

  @override
  String get architectUnitMeters => 'Meters (m)';

  @override
  String get architectUnitCm => 'Centimeters (cm)';

  @override
  String get architectStoreys => 'Storeys';

  @override
  String get architectStoreyCount => 'Number of Storeys';

  @override
  String get architectStoreyHeight => 'Typical Floor Height (m)';

  @override
  String get architectGroundHeight => 'Ground Floor Height (m)';

  @override
  String get architectDynamicGridAxes => 'Dynamic Grid Axes';

  @override
  String get architectGridAxesX => 'Axes on X';

  @override
  String get architectGridAxesY => 'Axes on Y';

  @override
  String get architectGridSpacingX => 'Spacing X (m)';

  @override
  String get architectGridSpacingY => 'Spacing Y (m)';

  @override
  String get architectCategoryPlan => 'Plan';

  @override
  String get architectCategoryBuild => 'Building';

  @override
  String get architectCategoryDrawing => '2D';

  @override
  String get architectToolCategories => 'Categories';

  @override
  String get architectToolSelect => 'Select';

  @override
  String get architectToolWall => 'Wall';

  @override
  String get architectToolDoor => 'Door';

  @override
  String get architectToolMeasure => 'Measure';

  @override
  String get architectWallThickness => 'Thk.';

  @override
  String get architectWallSingle => 'Single';

  @override
  String get architectWallChained => 'Chain';

  @override
  String get architectFinishChained => 'End';

  @override
  String get architectDoorWidth => 'Width';

  @override
  String get architectDoorHeight => 'Height';

  @override
  String get architectDoorSill => 'Sill (hp)';

  @override
  String get architectDoorHingeLeft => 'Left';

  @override
  String get architectDoorHingeRight => 'Right';

  @override
  String get architectDoorSwingIn => 'Swing Inward';

  @override
  String get architectDoorSwingOut => 'Swing Outward';

  @override
  String get architectDoorSelectWallPrompt => 'Tap on a wall to place door';

  @override
  String get architectDoorSpecId => 'Mark (ID)';

  @override
  String get architectDoorHingeSide => 'Hinge';

  @override
  String get architectDoorSwingDirection => 'Opening';

  @override
  String get architectDoorFlipSwing => 'Flip swing (in/out)';

  @override
  String get architectDoorFlipHinge => 'Flip hinge (left/right)';

  @override
  String get architectWallDrawPrompt => 'Tap to start wall, tap again to place';

  @override
  String get architectView2D => '2D Plan';

  @override
  String get architectView3D => '3D Model';

  @override
  String get architectResetView => 'Reset View';

  @override
  String get architectCreateProject => 'Create Project';

  @override
  String get architectToolZone => 'Rooms';

  @override
  String get architectToolApartment => 'Apartments';

  @override
  String get architectZoneDragPrompt => 'Drag to draw room zone';

  @override
  String get architectZoneDrawPrompt => 'Points → close';

  @override
  String get architectZoneTapFirstPoint =>
      'Tap canvas to place start point (1)';

  @override
  String architectZoneNextPointPrompt(int count) {
    return 'Point $count: Tap for next point or select 1 to close';
  }

  @override
  String get architectZoneClose => 'Finish';

  @override
  String get architectZoneUndoPoint => 'Undo Point';

  @override
  String get architectZoneCancelDraft => 'Cancel';

  @override
  String get architectZonePointSnapStart => 'Close zone (1st point)';

  @override
  String get architectZoneSelfIntersectError =>
      'Self-intersecting polygon boundary is not allowed';

  @override
  String get architectZoneMinPointsError => 'A zone requires at least 3 points';

  @override
  String architectZoneExtrudeOffset(String dist) {
    return 'Extruded edge: $dist m';
  }

  @override
  String architectZoneCleaned(int count) {
    return 'Removed $count redundant/orphan vertices';
  }

  @override
  String architectZonePointsCount(int count) {
    return 'Points: $count';
  }

  @override
  String get architectZoneAlignH => 'Straightened 0°';

  @override
  String get architectZoneAlignV => 'Straightened 90°';

  @override
  String architectZoneCreated(String name, String area) {
    return 'Zone $name ($area m²) created';
  }

  @override
  String get architectZoneDeleted => 'Zone deleted';

  @override
  String get architectZoneMerged => 'Corners merged';

  @override
  String get architectZoneProperties => 'Zone Properties';

  @override
  String get architectZoneName => 'Room Name';

  @override
  String get architectZoneCategory => 'Category';

  @override
  String get architectZoneTargetArea => 'Target Area';

  @override
  String get architectZoneAreaLabel => 'Area';

  @override
  String get architectZonePerimeterLabel => 'Perimeter';

  @override
  String get architectDeleteZone => 'Delete Zone';

  @override
  String get architectZoneAutoAlign => 'Straighten Angles (90°)';

  @override
  String get architectZoneUndoAlign => 'Undo Straighten';

  @override
  String get architectZoneAutoAlignSuccess => 'Angles straightened to 90°';

  @override
  String get architectZoneRotate => 'Rotation';

  @override
  String get architectZoneMove => 'Move Zone';

  @override
  String get architectZoneOffset => 'Offset';

  @override
  String get architectZoneSave => 'Save';

  @override
  String get architectZoneCancel => 'Cancel';

  @override
  String get architectZoneEditMode => 'Zone Edit & Transform';

  @override
  String get architectZoneUndoAction => 'Undo';

  @override
  String get architectZoneRedoAction => 'Redo';

  @override
  String architectZoneMovedDistance(String dist) {
    return 'Moved: $dist m';
  }

  @override
  String get architectZoneQuickRect => 'Rectangle';

  @override
  String get architectZoneQuickPoly => 'Freeform';

  @override
  String get architectZoneNumber => 'Room No.';

  @override
  String get architectZoneNumberPrompt => 'No.';

  @override
  String get architectZoneFinishes => 'Room Finishes';

  @override
  String get architectZoneFloorFinish => 'Floor Finish';

  @override
  String get architectZoneWallFinish => 'Wall Finish';

  @override
  String get architectZoneCeilingFinish => 'Ceiling Finish';

  @override
  String get architectZoneClearHeight => 'Clear Height (m)';

  @override
  String get architectZoneBoundaryAuto => 'Auto Boundaries';

  @override
  String get architectZoneBoundaryAutoDesc =>
      'Dynamically conforms when walls change';

  @override
  String get architectZoneBoundaryManual => 'Manual Correction';

  @override
  String get architectZoneBoundaryManualDesc =>
      'Fixed boundaries without dynamic updates';

  @override
  String get architectZoneModeAuto => 'Auto';

  @override
  String get architectZoneModeManual => 'Manual';

  @override
  String get architectZoneAutoPrompt =>
      'Tap inside an enclosed room to auto-detect boundary';

  @override
  String get architectZoneAutoFailed => 'Room is not fully enclosed by walls';

  @override
  String get architectZoneMergeDialogTitle => 'Merge Rooms';

  @override
  String architectZoneMergeDialogMessage(String zoneA, String zoneB) {
    return 'The separating wall between \"$zoneA\" and \"$zoneB\" was removed. Would you like to merge them into a single room?';
  }

  @override
  String get architectZoneMergeConfirm => 'Merge Rooms';

  @override
  String get architectZoneMergeKeepSeparate => 'Keep Separate';

  @override
  String architectZoneMergedSuccess(String name) {
    return 'Rooms merged into $name';
  }

  @override
  String get architectZoneScheduleTitle => 'Room Schedule';

  @override
  String get architectZoneScheduleTotalArea => 'Total Net Area';

  @override
  String get architectZoneScheduleRoomCount => 'Rooms Count';

  @override
  String get architectZoneSchedulePlaceOnDrawing => 'Place on Drawing';

  @override
  String get architectZoneScheduleRemoveFromDrawing => 'Remove from Drawing';

  @override
  String get architectZoneScheduleTablePlaced =>
      'Schedule table placed on drawing';

  @override
  String get architectZoneScheduleCopy => 'Copy Schedule';

  @override
  String get architectZoneScheduleCopied => 'Room schedule copied to clipboard';

  @override
  String get architectZoneScheduleNoRooms =>
      'No zones created in active storey';

  @override
  String get architectZoneScheduleColNo => '№';

  @override
  String get architectZoneScheduleColName => 'Room';

  @override
  String get architectZoneScheduleColArea => 'Area (m²)';

  @override
  String get architectZoneScheduleColPerimeter => 'Perim. (m)';

  @override
  String get architectZoneScheduleColFloor => 'Floor';

  @override
  String get architectZoneScheduleColWalls => 'Walls';

  @override
  String get architectZoneScheduleColCeiling => 'Ceiling';

  @override
  String get architectZoneScheduleColHeight => 'H (m)';

  @override
  String get architectToolZoneTable => 'Zone Table';

  @override
  String get architectToolZoneTableTooltip =>
      'Place room schedule table on canvas';

  @override
  String get architectZoneTableBarTitle => 'Room Schedule Table';

  @override
  String get architectZoneTableBarHint =>
      'Click on the drawing to place the table';

  @override
  String get architectZoneTableBarMoveHint =>
      'Drag table on canvas to reposition';

  @override
  String get architectZoneTablePlaced => 'Table placed on drawing';

  @override
  String get architectZoneTableRemoved => 'Table removed from drawing';

  @override
  String get architectZoneTableRemove => 'Remove Table';

  @override
  String get architectZoneTableBackToZones => 'Back to Rooms';

  @override
  String get architectZoneTableActionPlace => 'Place Table';

  @override
  String get architectZoneTableConfirmPlacement => 'Confirm placement';

  @override
  String get architectZoneTableCancelPlacement => 'Cancel placement';

  @override
  String get architectZoneTablePendingHint =>
      'Tap to reposition, or confirm placement with the checkmark';

  @override
  String get architectZoneContextMenu => 'Room Options';

  @override
  String get architectZoneEditContour => 'Edit';

  @override
  String get architectZonePresetsDialogTitle => 'Room presets';

  @override
  String get architectZonePresetsDialogSubtitle =>
      'Default name and finishes for each room category';

  @override
  String get architectZonePresetsResetCategory => 'Reset Category Defaults';

  @override
  String get architectZonePresetsResetAll => 'Reset all';

  @override
  String get architectZonePresetsSaved => 'Room type presets saved';

  @override
  String get architectZonePresetsTooltip =>
      'Predefine room types and default finishes';

  @override
  String get architectZoneFloorLaminate => 'Laminate';

  @override
  String get architectZoneFloorGranite => 'Porcelain tile';

  @override
  String get architectZoneFloorTerracotta => 'Terracotta';

  @override
  String get architectZoneFloorParquet => 'Parquet';

  @override
  String get architectZoneFloorCarpet => 'Carpet';

  @override
  String get architectZoneFloorConcrete => 'Polished Concrete';

  @override
  String get architectZoneWallLatex => 'Latex paint';

  @override
  String get architectZoneWallFaience => 'Faience';

  @override
  String get architectZoneWallPlaster => 'Dec. plaster';

  @override
  String get architectZoneWallWallpaper => 'Wallpaper';

  @override
  String get architectZoneWallExposedBrick => 'Exposed Brick';

  @override
  String get architectZoneCeilingLatex => 'Latex paint';

  @override
  String get architectZoneCeilingGypsum => 'Gypsum Board';

  @override
  String get architectZoneCeilingSuspended => 'Suspended Ceiling';

  @override
  String get architectZoneCeilingConcrete => 'Exposed Concrete';

  @override
  String get staircaseAutoGenerate => 'Generate stair openings';

  @override
  String staircaseAutoAdded(int count) {
    return 'Stair openings added: $count';
  }

  @override
  String get staircaseAutoExisting => 'The stair openings are already placed.';

  @override
  String get staircaseAutoNotFound =>
      'No opening was found. Draw it with the Staircase tool.';

  @override
  String staircaseAutoMissing(String levels) {
    return 'Missing stair opening at $levels.';
  }

  @override
  String get bimToolGroupUnderlay => 'Underlay';

  @override
  String get bimToolGroupStructure => 'Structure';

  @override
  String get bimToolGroupChecks => 'Checks';

  @override
  String get bimGenerateSupportsAction => 'Generate columns and walls';

  @override
  String get bimSupportSpacingAction => 'Spacing';

  @override
  String get architectToolAxis => 'Axes';

  @override
  String get architectAxisDrawPrompt =>
      'Tap start and end points to draw an axis';

  @override
  String get architectAxesResequenced => 'Axes resequenced successfully';

  @override
  String get architectAxesAligned => 'Axes extents aligned';

  @override
  String get architectAxisAligned => 'Axis aligned with parallel axes';

  @override
  String architectAxisRenamed(String name) {
    return 'Axis renamed to $name';
  }

  @override
  String get resequenceGridAxesAction => 'Resequence Axes';

  @override
  String get alignGridAxesAction => 'Align All Axes';

  @override
  String get alignGridAxisAction => 'Align Extents';

  @override
  String get architectAxisOrientationV => 'Vertical';

  @override
  String get architectAxisOrientationH => 'Horizontal';

  @override
  String get architectAxisDeleted => 'Axis deleted';

  @override
  String get architectAxisMoved => 'Axis moved';

  @override
  String get architectDebugLogs => 'Diagnostic Logs';

  @override
  String get architectClearLogs => 'Clear Logs';

  @override
  String get architectCopyLogs => 'Copy';

  @override
  String get architectNoLogs => 'No logs recorded yet';

  @override
  String architectDoorPlaced(String specId, int width, int height) {
    return 'Door $specId ($width/$height) placed';
  }

  @override
  String get bimProjectType => 'Project Type';

  @override
  String get bimProjectStructural => 'Structural BiM';

  @override
  String get bimProjectArchitectural => 'Architectural BiM';

  @override
  String get bimProjectStructuralDesc =>
      'Load-bearing elements, columns, beams, shear walls, slabs, seismic & load analysis';

  @override
  String get bimProjectArchitecturalDesc =>
      'Walls, doors, windows, spaces, finishes, stairs, full architectural drafting';

  @override
  String get bimProjectFilterAll => 'All';

  @override
  String get bimProjectFilterStructural => 'Structural';

  @override
  String get bimProjectFilterArchitectural => 'Architectural';

  @override
  String get architectToolWindow => 'Window';

  @override
  String get architectToolColumn => 'Column';

  @override
  String get architectToolBeam => 'Beam';

  @override
  String get architectToolSlab => 'Slab';

  @override
  String get architectToolOpening => 'Opening';

  @override
  String get architectToolStair => 'Stairs';

  @override
  String get architectToolDimension => 'Dimension';

  @override
  String get architectToolLevel => 'Level';

  @override
  String get architectToolText => 'Text';

  @override
  String get architectToolCadLine => 'Line';

  @override
  String get architectToolPolyline => 'Polyline';

  @override
  String get architectPolylineHint =>
      'Draw connected segments as one object. Select it and drag a vertex or its leader dot to reshape it.';

  @override
  String get architectToolCadRect => 'Rectangle';

  @override
  String get architectToolCadCircle => 'Circle';

  @override
  String get architectToolCadArc => 'Arc';

  @override
  String get architectToolMask => 'Mask';

  @override
  String get architectToolLeader => 'Multileader';

  @override
  String get architectToolSpline => 'Spline';

  @override
  String get architectToolCadEllipse => 'Ellipse';

  @override
  String get architectToolRoofSlope => 'Roof Slope';

  @override
  String get architectLineStartCap => 'Start Element';

  @override
  String get architectLineEndCap => 'End Element';

  @override
  String get architectLineCapNone => 'None';

  @override
  String get architectLineCapArrowFilled => 'Filled Arrow';

  @override
  String get architectLineCapArrowOpen => 'Open Arrow';

  @override
  String get architectLineCapDotFilled => 'Filled Dot';

  @override
  String get architectLineCapDotOpen => 'Open Dot';

  @override
  String get architectLineCapTick => 'Architectural Tick';

  @override
  String get architectLineCapSize => 'End Cap Size';

  @override
  String get architectLineCurved => 'Curved Line';

  @override
  String get architectLineCurveHint => 'Bend line into a circular arc';

  @override
  String get architectMaskBorder => 'Border Frame';

  @override
  String get architectMaskBorderShow => 'Show Border Frame';

  @override
  String get architectPolylineModeArc => 'Arc Segment';

  @override
  String get architectPolylineModeLine => 'Line Segment';

  @override
  String get architectPolylineClose => 'Close contour';

  @override
  String get architectPolylineWidth => 'Width';

  @override
  String get architectRoofSlopeFormat => 'Slope Format';

  @override
  String get architectRoofSlopePercent => 'Percent (%)';

  @override
  String get architectRoofSlopeDegree => 'Degrees (°)';

  @override
  String get architectRoofSlopeBoth => 'Both (° and %)';

  @override
  String get architectRoofSlopeReverse => 'Reverse Direction';

  @override
  String get architectRoofSlopeDownslope => 'Downslope';

  @override
  String get architectRoofSlopeUpslope => 'Upslope';

  @override
  String get architectRoofSlopeHint =>
      'Tap on a roof plane or pathway to place a slope arrow';

  @override
  String get architectEllipseMajorRadius => 'Major Radius';

  @override
  String get architectEllipseMinorRadius => 'Minor Radius';

  @override
  String get architectEllipseArc => 'Elliptical Arc';

  @override
  String get architectLeaderNote => 'Note';

  @override
  String get architectLeaderPrompt => 'Enter note text';

  @override
  String get architectWindowWidth => 'Width';

  @override
  String get architectOpeningWidthShort => 'W';

  @override
  String get architectOpeningHeightShort => 'H';

  @override
  String get architectOpeningSillShort => 'S';

  @override
  String get architectOpeningCasingTitle => 'Casing';

  @override
  String get architectOpeningCasingWidth => 'Width';

  @override
  String get architectOpeningCasingThickness => 'Thickness';

  @override
  String get architectOpeningCasingLeft => 'Left';

  @override
  String get architectOpeningCasingRight => 'Right';

  @override
  String get architectOpeningCasingBottom => 'Bottom';

  @override
  String get architectOpeningCasingExtension => 'Below sill';

  @override
  String get architectWindowHeight => 'Height';

  @override
  String get architectWindowSill => 'Sill';

  @override
  String get architectWindowFlipSide => 'Flip exterior/interior side';

  @override
  String get architectColumnShape => 'Shape';

  @override
  String get architectColumnRect => 'Rect.';

  @override
  String get architectColumnCircle => 'Circular';

  @override
  String get architectColumnSize => 'Size';

  @override
  String get architectColumnBaseOffset => 'Offset h';

  @override
  String get architectBeamSize => 'Size';

  @override
  String get architectStairWidth => 'Width';

  @override
  String get architectStairSteps => 'Steps';

  @override
  String get architectOpeningType => 'Type';

  @override
  String get architectOpeningShaft => 'Shaft';

  @override
  String get architectOpeningVoid => 'Slab';

  @override
  String get architectLevelElevation => 'Elevation / section';

  @override
  String get architectAnnotationText => 'Text';

  @override
  String get architectUnderlayToggle => 'CAD Underlay';

  @override
  String architectWindowPlaced(String specId, int width, int height) {
    return 'Window $specId ($width/$height) placed';
  }

  @override
  String architectColumnPlaced(String label) {
    return 'Column $label placed';
  }

  @override
  String get architectBeamPlaced => 'Beam placed';

  @override
  String get architectStairPlaced => 'Stairs placed';

  @override
  String get architectOpeningPlaced => 'Opening placed';

  @override
  String get architectDimensionPlaced => 'Dimension line placed';

  @override
  String get architectLevelPlaced => 'Level marker placed';

  @override
  String get architectAnnotationPlaced => 'Annotation placed';

  @override
  String get architectCadShapePlaced => 'CAD shape placed';

  @override
  String get architectCategoryStructure => 'Structure';

  @override
  String get architectCategorySpaces => 'Spaces';

  @override
  String get architectCategoryAnnotations => 'Dimensions & text';

  @override
  String get architectCategoryCad => 'Drafting';

  @override
  String selectedElement(String id) {
    return 'Selected: $id';
  }

  @override
  String get architectWizardTitle => 'New Architectural Project';

  @override
  String get architectWizardSubtitle => 'Quick parametric project setup';

  @override
  String get architectWizardSectionStoreys => 'Storeys & Heights';

  @override
  String get architectWizardSectionGrid => 'Structural Grid (Axes)';

  @override
  String get architectWizardSectionWalls => 'Wall Types & Balcony Parapet';

  @override
  String get architectWizardParapetTitle => 'Balcony Parapet (12 cm curb)';

  @override
  String architectWizardParapetHeightInfo(String height, String level) {
    return 'Code height: $height m ($level)';
  }

  @override
  String get architectWizardParapetUnder5 => 'up to 5th storey';

  @override
  String get architectWizardParapetOver5 => 'above 5th storey / >20m';

  @override
  String get architectWizardParapetFinishCap => 'With Coping Cap';

  @override
  String get architectWizardParapetFinishPipe =>
      'With Handrail Pipe on Posts (+15 cm)';

  @override
  String get architectWizardCreateAction => 'Create Project & Start';

  @override
  String get wallTypeExt25Eps12 => 'Exterior 25+12 EPS (37 cm)';

  @override
  String get wallTypeInt12Partition => 'Partition 12 cm';

  @override
  String get wallTypeExt25Brick => 'Brick 25 cm (no insulation)';

  @override
  String get wallTypeParapet12 => 'Balcony Parapet 12 cm';

  @override
  String get architectDefaultProjectName => 'Architectural Project';

  @override
  String architectStoreyCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Storeys',
      one: '1 Storey',
    );
    return '$_temp0';
  }

  @override
  String get architectLaunchWizard => 'Start with Architectural Wizard';

  @override
  String get architectUnitMm => 'Millimeters (mm)';

  @override
  String get architectUnitFeet => 'Feet (ft)';

  @override
  String get architectUnitInches => 'Inches (in)';

  @override
  String get architectUnitSystem => 'Dimensions System';

  @override
  String get architectUnitSystemMetric => 'Metric (m, cm, mm)';

  @override
  String get architectUnitSystemImperial => 'Imperial (ft, in)';

  @override
  String get architectWizardStep1 => '1. Units';

  @override
  String get architectWizardStep2 => '2. Axes';

  @override
  String get architectWizardStep3 => '3. Storeys';

  @override
  String get architectWizardStep1Subtitle =>
      'Project name and dimensions system';

  @override
  String get architectWizardStep2Subtitle => 'Grid axes and spacing';

  @override
  String get architectWizardStep3Subtitle => 'Storey elevations and heights';

  @override
  String get architectWizardNext => 'Next';

  @override
  String get architectWizardBack => 'Back';

  @override
  String get architectWallCore => 'Core thickness';

  @override
  String get architectWallInsulation => 'EPS Insulation';

  @override
  String architectWallTotalThickness(String thickness) {
    return 'Total: $thickness';
  }

  @override
  String get architectParapetCurb => 'Curb thickness';

  @override
  String get architectParapetHeightLabel => 'Parapet height';

  @override
  String get architectWallLength => 'Length';

  @override
  String get architectWallDirection => 'Direction';

  @override
  String get architectWallEnd => 'End';

  @override
  String get architectWallContinue => 'Next';

  @override
  String get architectWallReferenceCenter => 'Axis';

  @override
  String get architectWallReferenceLeft => 'Left';

  @override
  String get architectWallReferenceRight => 'Right';

  @override
  String get architectWallInsertPoint => 'Point';

  @override
  String architectWallEndpointValue(int endpoint, String distance) {
    return '$endpoint · $distance';
  }

  @override
  String get architectWallEndpointClearance => 'Core end offset';

  @override
  String get architectMagnetHelp => 'Snap to walls, axes and drawing points.';

  @override
  String get architectWallDraftHint => 'Hold → point · 2 fingers → zoom';

  @override
  String get architectColumnPlacementHint =>
      'Hold → place · Tap → select · X → cancel';

  @override
  String get architectEditHoldHint => 'Hold → edit · longer → menu';

  @override
  String get architectNavigationHint => 'Drag to pan; tap an object to edit.';

  @override
  String get architectWallEditRejected => 'Opening or wall too short.';

  @override
  String get architectSaveFailed => 'Save failed. Check storage.';

  @override
  String get architectWallExterior => 'Exterior';

  @override
  String get architectWallPartition => 'Partition';

  @override
  String get architectWallBrick => 'Brick';

  @override
  String get architectWallConcrete => 'Concrete';

  @override
  String get architectWallParapet => 'Parapet';

  @override
  String get architectWallReferenceInner => 'Inside';

  @override
  String get architectWallReferenceOuter => 'Outside';

  @override
  String get architectWallFlipSide => 'Flip exterior side';

  @override
  String get architectSelectionMulti => 'Multi';

  @override
  String get architectSelectionMove => 'Move';

  @override
  String get architectMoveFree => 'Free';

  @override
  String get architectMoveTransverse => 'Across';

  @override
  String get architectMoveOffset => 'Offset…';

  @override
  String get architectMoveStop => 'Stop';

  @override
  String get architectMoveHelp =>
      'Move freely, across the element, or by an exact signed offset.';

  @override
  String get architectSelectConnected => 'Connected';

  @override
  String get architectSelectSimilar => 'By type';

  @override
  String get architectSelectSimilarHelp =>
      'Select all elements in the selected categories on the active storey.';

  @override
  String get architectContextMenu => 'Menu';

  @override
  String architectSelectionCount(int count) {
    return '$count items';
  }

  @override
  String architectSelectionWallsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count walls',
      one: '1 wall',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionColumnsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count columns',
      one: '1 column',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionBeamsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beams',
      one: '1 beam',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionSlabsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slabs',
      one: '1 slab',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionMixedSummary(int count, String details) {
    return '$count items: $details';
  }

  @override
  String get architectDeselect => 'Deselect';

  @override
  String get architectProperties => 'Properties';

  @override
  String get architectWallExtend => 'Extend';

  @override
  String get architectWallJoin => 'Join';

  @override
  String get architectOperationRejected => 'Cannot apply here.';

  @override
  String get architectPropertyHeight => 'Height';

  @override
  String get architectPropertyWidth => 'Width';

  @override
  String get architectPropertyDepth => 'Depth';

  @override
  String get architectPropertyThickness => 'Thk.';

  @override
  String get architectPropertyCore => 'Core';

  @override
  String get architectPropertyInsulation => 'Insul.';

  @override
  String get architectPropertyAngle => 'Angle';

  @override
  String get architectPathwayEditAngle => 'Edit angle';

  @override
  String get architectPathwayAngleConflict =>
      'This angle conflicts with an existing pathway connection or alignment.';

  @override
  String get architectPropertySteps => 'Steps';

  @override
  String get architectPropertySill => 'Sill';

  @override
  String get architectPropertyOffset => 'Offset';

  @override
  String get architectPropertyBaseOffset => 'Base H';

  @override
  String get architectPropertyCutDisplay => 'Cut View';

  @override
  String get architectCutDisplayAuto => 'Auto';

  @override
  String get architectCutDisplayProjected => 'Projected';

  @override
  String get architectCutDisplayCut => 'Cut';

  @override
  String get architectCutDisplayOverhead => 'Overhead';

  @override
  String get architectStoreyCutPlane => 'Cut H';

  @override
  String get architectPropertySize => 'Size';

  @override
  String get architectPropertyName => 'Name';

  @override
  String get architectWallExtendHint => 'Pick target';

  @override
  String get architectWallCut => 'Cut';

  @override
  String get architectWallCutHint => 'Tap the part between crossings';

  @override
  String get architectWallDetach => 'Detach';

  @override
  String get architectWallAttach => 'Attach';

  @override
  String get architectWallAttachSelectSecond => 'Select a touching wall';

  @override
  String get architectWallAttachSuccess => 'Walls connected';

  @override
  String get architectWallAttachIncompatible => 'Walls must touch to connect';

  @override
  String get architectWallDetachSuccess => 'Wall detached';

  @override
  String get architectWallDetachPrompt => 'Detach wall';

  @override
  String get architectOffsetDynamicDistance => 'Offset distance';

  @override
  String get architectWallMagnet => 'Magnet';

  @override
  String get architectWallAlign => 'Align';

  @override
  String get architectWallMirror => 'Flip';

  @override
  String get architectWallSplit => 'Split';

  @override
  String get architectWallSplitHint => 'Split: two points across walls';

  @override
  String get architectWallSplitSurfaceHint => 'Click to confirm surface';

  @override
  String get architectWallSplitDirectionHint => 'Click for cut direction';

  @override
  String get architectWallSplitPromptPickFirst => 'Specify first split point';

  @override
  String get architectWallSplitPromptPickSecond => 'Specify second split point';

  @override
  String get architectWallSplitPromptPickSide =>
      'Click the side to keep selected';

  @override
  String get architectWallSplitPerpendicular => 'Perpendicular';

  @override
  String get architectWallSplitSide1 => 'Side 1';

  @override
  String get architectWallSplitSide2 => 'Side 2';

  @override
  String get architectWallSplitBoth => 'Both';

  @override
  String get architectWallClearance => 'Core clearance';

  @override
  String get architectGridNone => 'None';

  @override
  String get architectGridCustom => 'Custom';

  @override
  String architectGridBays(int x, int y) {
    return 'Bays $x × $y';
  }

  @override
  String get architectGridPickerHelp =>
      'Drag to choose bays. Each direction has one more axis than bays. Tap a dimension on the grid to edit it.';

  @override
  String get architectGridFewer => 'Fewer bays';

  @override
  String get architectGridMore => 'More bays';

  @override
  String get architectWizardUnitsShort => 'Units';

  @override
  String get architectWizardGridShort => 'Axes';

  @override
  String get architectWizardWallsShort => 'Walls';

  @override
  String get architectWizardTitleShort => 'New project';

  @override
  String architectGridSpanLabel(String axes, String value) {
    return 'Spacing $axes: $value';
  }

  @override
  String get architectGridParkingHelp => 'Parking grid';

  @override
  String get architectGridResidentialHelp => 'Residential grid';

  @override
  String get architectGridVillaHelp => 'House grid';

  @override
  String get architectGridModularHelp => 'Office grid';

  @override
  String get architectGridNoneHelp => 'Start without axes';

  @override
  String get architectRadius => 'Radius';

  @override
  String get architectShapeWidth => 'Width';

  @override
  String get architectShapeHeight => 'Height';

  @override
  String get architectFenestrationEditor => 'Window & Door Designer';

  @override
  String get architectFenestrationCreateNew => 'Create New';

  @override
  String get architectFenestrationEditStyle => 'Edit Model';

  @override
  String get architectFenestrationStyle => 'Opening Model';

  @override
  String get architectFenestrationSave => 'Save to Library';

  @override
  String get architectFenestrationSaveSuccess => 'Model saved to library';

  @override
  String get architectFenestrationDelete => 'Delete from Library';

  @override
  String get architectFenestrationDeleteSuccess => 'Model deleted from library';

  @override
  String architectFenestrationDeleteConfirm(String name) {
    return 'Delete \"$name\" from library?';
  }

  @override
  String get architectFenestrationLibrary => 'Openings Library';

  @override
  String get architectFenestrationCasing => 'Trim / Casing';

  @override
  String get architectFenestrationCasingWidth => 'Casing Width';

  @override
  String get architectFenestrationCasingProjection => 'Casing Projection';

  @override
  String get architectFenestrationCasingPlacement => 'Casing Position';

  @override
  String get architectFenestrationCasingExterior => 'Exterior';

  @override
  String get architectFenestrationCasingInterior => 'Interior';

  @override
  String get architectFenestrationCasingBoth => 'Both Sides';

  @override
  String get architectFenestrationFrame5Chamber => '5-Chamber Frame (70 mm)';

  @override
  String get architectFenestrationFrameFaceWidth => 'Frame Face';

  @override
  String get architectFenestrationGlazingDouble => 'Double Glazing (24 mm)';

  @override
  String get architectFenestrationGlazingThickness => 'Glazing Thickness';

  @override
  String get architectFenestrationSplitH => 'Split Horizontally';

  @override
  String get architectFenestrationSplitV => 'Split Vertically';

  @override
  String get architectFenestrationRemoveSplit => 'Remove Split';

  @override
  String get architectFenestrationPaneType => 'Pane Type';

  @override
  String get architectFenestrationPaneFixed => 'Fixed Glazing';

  @override
  String get architectFenestrationPaneTurnLeft => 'Casement Left';

  @override
  String get architectFenestrationPaneTurnRight => 'Casement Right';

  @override
  String get architectFenestrationPaneTiltTurn => 'Tilt & Turn';

  @override
  String get architectFenestrationPaneTopHopper => 'Top Hopper';

  @override
  String get architectFenestrationPaneDoorLeaf => 'Door Leaf';

  @override
  String get architectFenestrationPaneSolidPanel => 'Solid Panel';

  @override
  String get architectFenestrationDimensions => 'Dimensions';

  @override
  String get architectFenestrationProfile => 'Profile & Glass';

  @override
  String get architectFenestrationDivisions => 'Raster & Panes';

  @override
  String get architectFenestrationPresets => 'Presets';

  @override
  String get architectFenestrationViewElevation => 'Elevation';

  @override
  String get architectFenestrationView3D => '3D View';

  @override
  String get architectFenestrationViewPlan => 'Plan (2D)';

  @override
  String get architectFenestrationIncludeBottomCasing =>
      'Include Bottom Casing';

  @override
  String get architectFenestrationWallContextHelp =>
      'Casing sits on exterior face of wall & insulation without cutting wall';

  @override
  String get architectFenestrationApplyToProject => 'Apply to Project';

  @override
  String get architectFenestrationCustom => 'Custom';

  @override
  String get architectFenestrationPreset => 'Standard Preset';

  @override
  String get architectFenestrationSelectStyle => 'Select Opening Model';

  @override
  String get architectFenestrationStep1 => '1. Frame & Grid';

  @override
  String get architectFenestrationStep2 => '2. Operability';

  @override
  String get architectFenestrationStep3 => '3. Infill & Muntins';

  @override
  String get architectFenestrationNextStep => 'Next Step';

  @override
  String get architectFenestrationPrevStep => 'Previous Step';

  @override
  String get architectFenestrationMuntins => 'Muntins / Glazing Bars';

  @override
  String get architectFenestrationMuntinCols => 'Vertical Muntins';

  @override
  String get architectFenestrationMuntinRows => 'Horizontal Muntins';

  @override
  String get architectFenestrationMuntinWidth => 'Muntin Width';

  @override
  String get architectFenestrationMuntinNone => 'No Muntins';

  @override
  String get architectFenestrationMuntinClassic => 'Classic 2x2';

  @override
  String get architectFenestrationMuntinVictorian => 'Georgian 2x3';

  @override
  String get architectFenestrationMuntinGrid3x3 => 'Grid 3x3';

  @override
  String get architectFenestrationSashProfile => 'Inner Sash Frame';

  @override
  String get architectFenestrationExactDimension => 'Set Exact Dimension';

  @override
  String get architectFenestrationLeafWidth => 'Leaf Width';

  @override
  String get architectFenestrationLeafHeight => 'Leaf Height';

  @override
  String get architectFenestrationInfillGlazing => 'Glazing (Glass)';

  @override
  String get architectFenestrationInfillSolid => 'Solid Panel';

  @override
  String get architectFenestrationAddTransom => 'Add Transom (Horiz.)';

  @override
  String get architectFenestrationAddMullion => 'Add Mullion (Vert.)';

  @override
  String get architectFenestrationSelectedLeaf => 'Selected Pane';

  @override
  String get architectFenestrationCasingColor => 'Casing Color';

  @override
  String get architectFenestrationMountingPlane => 'Mounting Plane';

  @override
  String get architectFenestrationMountingPlaneHelp =>
      'Centered inside brick core with exterior casing trim';

  @override
  String get architectFenestrationWithCasing => 'With casing';

  @override
  String get architectRadialMove => 'Drag';

  @override
  String get architectToolDrag => 'Drag';

  @override
  String get architectToolDragDesc =>
      'Pick a base point anywhere, then its destination. Hold for a precise point above your finger.';

  @override
  String get architectDragPickBasePoint => 'Pick base point';

  @override
  String get architectDragPickTargetPoint => 'Pick target point';

  @override
  String get architectDragSuccess => 'Element moved successfully';

  @override
  String get snapAlignPoint1 => 'Alignment with Point 1';

  @override
  String get architectRadialEdit => 'Edit';

  @override
  String get architectRadialDelete => 'Delete';

  @override
  String get architectRadialDuplicate => 'Duplicate';

  @override
  String get architectRadialRename => 'Rename';

  @override
  String get architectRadialRotate => 'Rotate';

  @override
  String get architectRadialFlip => 'Flip';

  @override
  String get architectRadialProperties => 'Info';

  @override
  String get architectRadialPoint => 'Point';

  @override
  String get architectRadialSplit => 'Split';

  @override
  String get architectRadialCut => 'Cut';

  @override
  String get architectRadialOffset => 'Offset';

  @override
  String get architectMirrorMove => 'Mirror';

  @override
  String get architectMirrorMoveTooltip =>
      'Mirror; optionally keep the original';

  @override
  String get architectMirrorCopy => 'Mirror+';

  @override
  String get architectMirrorCopyTooltip => 'Mirror copy';

  @override
  String get architectMirrorPromptPickAnchor => 'Pick mirror anchor';

  @override
  String get architectMirrorPromptPickAxis => 'Pick second axis point';

  @override
  String get architectMirrorAxisVertical => 'Vertical';

  @override
  String get architectMirrorAxisHorizontal => 'Horizontal';

  @override
  String get architectEdgeDistance => 'Distance';

  @override
  String get architectRoofEdgeSizeInvalid =>
      'This size would make the roof outline invalid.';

  @override
  String get architectPolygonExactOffset => 'Exact offset';

  @override
  String get architectPolygonExactOffsetHint =>
      'Exact offset: drag an edge or vertex to set the direction, then enter the distance with the app keypad.';

  @override
  String get architectEdgeOffsetHint =>
      'Positive moves outward; negative moves inward. The distance is measured from the original edge.';

  @override
  String get architectVertexOffsetHint =>
      'Distance along the drag direction from the original vertex. Use ± to reverse the direction.';

  @override
  String get architectEdgeSelectHint => 'Select an edge';

  @override
  String get architectEdgeDistanceHint =>
      'Set the distance by moving the selected edge.';

  @override
  String get architectEdgeMoveHint =>
      'Move the edge parallel to itself, with both endpoints.';

  @override
  String get architectEdgeMove => 'Move edge';

  @override
  String get architectEdgePullHint =>
      'Pull the edge and retain its original corners.';

  @override
  String get architectEdgePull => 'Pull edge';

  @override
  String get dragDuplicateAction => 'Drag+';

  @override
  String get dragDuplicateHint => 'Drag to place the copy';

  @override
  String get structuralBeamNamePrefix => 'B';

  @override
  String get bimUnderlayReviewCompleteAction => 'Reviewed';

  @override
  String get bimUnderlayReviewCompleteTooltip =>
      'Mark the preserved elements and openings as reviewed';

  @override
  String get bimNewPoint => 'New point';

  @override
  String get bimNewPointHint => 'Drag the handle, then confirm.';

  @override
  String get architectNewPointPrompt => 'Position';

  @override
  String get architectNewPointInvalid => 'Avoid ends and openings';

  @override
  String get bimWallNewPointHelp =>
      'Adds connected wall segments. Split cuts and disconnects them.';

  @override
  String get architectCanvasLight => 'Light background';

  @override
  String get architectCanvasDark => 'Dark background';

  @override
  String get architectWallType => 'Wall type';

  @override
  String get architectWallFollowStorey => 'Follow storey';

  @override
  String get architectWallLeadingLine => 'Leading line';

  @override
  String get architectWallLeadingLineHelp =>
      'Choose the axis or face to follow for this and the following segments.';

  @override
  String get architectWallCoreThickness => 'Core thickness';

  @override
  String get architectPropertyTotal => 'Total';

  @override
  String get architectMaterialBrick => 'Brick';

  @override
  String get architectMaterialConcrete => 'Concrete';

  @override
  String get architectMaterialTimber => 'Timber';

  @override
  String get architectMaterialPanel => 'Thermal panel';

  @override
  String get architectInsulationXps => 'XPS';

  @override
  String get architectInsulationEps => 'EPS';

  @override
  String get architectInsulationStoneWool => 'Stone wool';

  @override
  String get architectSettings => 'Settings';

  @override
  String get architectGhostStoreys => 'Ghost storeys';

  @override
  String get architectGhostStoreyAboveOnly => 'Storey above only';

  @override
  String get architectUpperOverhangs => 'Upper floor erkers & balconies';

  @override
  String get architectUpperOverhangsHelp =>
      'Automatically display erkers and balconies from the floor above as dashed lines';

  @override
  String get architectOverhangErker => 'Erker';

  @override
  String get architectOverhangBalcony => 'Balcony';

  @override
  String get architectDrawingGrid => 'Grid';

  @override
  String get architectSnap => 'Snap';

  @override
  String get architectHandleOffsetLength => 'Handle leader line length';

  @override
  String get architectAxesWallThickness => 'Wall core for axes';

  @override
  String get architectAxesFromWallsHelp =>
      'Create axes through wall cores on this storey. Set the core thickness in Settings.';

  @override
  String get architectAxesNoMatchingWalls =>
      'No walls match the selected core thickness.';

  @override
  String architectAxesGenerated(int count) {
    return 'Added $count axes';
  }

  @override
  String get architectDimensionChain => 'Chain';

  @override
  String get architectDimensionScale => 'Dimension scale';

  @override
  String get architectDimensionSingle => 'Single';

  @override
  String get architectDimensionExterior => 'Exterior';

  @override
  String get architectDimensionExteriorHelp =>
      'Rows: openings, wall sections, overall core size with separate end insulation, axes. Row spacing follows drawing scale and text size. Facade openings and perpendicular axes are included automatically; picks on insulation reference the core.';

  @override
  String get architectDimensionInterior => 'Interior';

  @override
  String get architectDimensionInteriorHint =>
      'Select end walls and partitions, then position the line.';

  @override
  String get architectDimensionInteriorHelp =>
      'One row measures between the inner faces of parallel end walls, including both faces of intermediate partitions.';

  @override
  String get architectDimensionAddWalls => 'Add walls';

  @override
  String get architectDimensionEditPoints => 'Edit points';

  @override
  String get architectDimensionEditPointsHint =>
      'Tap a wall to add it, or a minus to remove it. The green check saves.';

  @override
  String get architectDimensionRemoveReference => 'Remove from dimension';

  @override
  String get architectDimensionKeepReferences =>
      'Add another reference before removing this one; a dimension needs two distinct endpoints.';

  @override
  String get architectDimensionConfirm => 'Save the displayed dimension';

  @override
  String get architectDimensionAddWallsHint =>
      'Select missing parallel walls, then confirm. The dimension line stays in place.';

  @override
  String get architectDimensionStartHint => 'Select the first measured point.';

  @override
  String get architectDimensionEndHint =>
      'Select the second measured point, then position the dimension line.';

  @override
  String get architectDimensionContinue => 'Continue';

  @override
  String get architectDimensionFinish => 'Finish';

  @override
  String get architectDimensionPlace => 'Place';

  @override
  String get architectDimensionChainHint =>
      'Select walls or points. Green check saves; minus removes a reference.';

  @override
  String get architectDimensionDirectionHint =>
      'Select a wall or line parallel to the dimension line.';

  @override
  String get architectDimensionPositionHint =>
      'Tap to position the dimension line, or enter an exact offset.';

  @override
  String get architectSelectionCycleHelp =>
      'Tap to select; repeated taps cycle overlaps. Hold for actions.';

  @override
  String get architectDimensionOverall => 'Overall dimension';

  @override
  String get architectDimensionSnap30cm => '30 cm';

  @override
  String get architectDimensionSnap40cm => '40 cm';

  @override
  String get architectDimensionNewPoint => 'New point';

  @override
  String get architectStoreyGround => 'Ground Floor';

  @override
  String get architectStoreyFloor => 'Floor';

  @override
  String architectSelectionDoorsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doors',
      one: '1 door',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionWindowsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count windows',
      one: '1 window',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionZonesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zones',
      one: '1 zone',
    );
    return '$_temp0';
  }

  @override
  String architectSelectionAxesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count axes',
      one: '1 axis',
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
  String get snapCorner => 'Corner';

  @override
  String get snapEdge => 'Edge';

  @override
  String get snapMerge => 'Merge';

  @override
  String get snapDoorJamb => 'Door jamb';

  @override
  String get snapWindowJamb => 'Window jamb';

  @override
  String get architectDoorSillNone => 'Sill: 0';

  @override
  String get architectDoorSillStep => 'Step: 15 cm';

  @override
  String get architectZoneCatLiving => 'Living Room';

  @override
  String get architectZoneCatBedroom => 'Bedroom';

  @override
  String get architectZoneCatKitchen => 'Kitchen';

  @override
  String get architectZoneCatCorridor => 'Corridor / Hall';

  @override
  String get architectZoneCatBathroom => 'Bathroom / WC';

  @override
  String get architectZoneCatTerrace => 'Terrace / Balcony';

  @override
  String get architectZoneCatStorage => 'Storage / Utility';

  @override
  String get architectZoneCatOffice => 'Home Office';

  @override
  String get architectZoneCatCustom => 'Custom Space';

  @override
  String get architectFenestrationPresetSingleCasement =>
      'Single casement window';

  @override
  String get architectFenestrationPresetDoubleCasement =>
      'Double casement window';

  @override
  String get architectFenestrationPresetDoubleWithCasing =>
      'Double casement with casing';

  @override
  String get architectFenestrationPresetTripleCasement =>
      'Triple casement window';

  @override
  String get architectFenestrationPresetWithTransom => 'Window with transom';

  @override
  String get architectFenestrationPresetDoorInterior => 'Interior door';

  @override
  String get architectFenestrationPresetDoorEntranceCasing =>
      'Entrance door with casing';

  @override
  String get architectFenestrationPresetDoorBalconyGlass =>
      'Glazed balcony door';

  @override
  String get architectFenestrationPresetBalconyDoorRight =>
      'Balcony door with right window';

  @override
  String get architectFenestrationPresetBalconyDoorLeft =>
      'Balcony door with left window';

  @override
  String get architectFenestrationPresetPortalDoorCenter =>
      'Portal door between side windows';

  @override
  String get architectCasingToggle => 'Casing around opening';

  @override
  String get architectDoorCasing => 'Casing';

  @override
  String get architectBrowseLibrary => 'Browse library...';

  @override
  String architectWallParapetPipe(int thickness, String height) {
    return 'Parapet $thickness cm (pipe h=${height}m)';
  }

  @override
  String architectWallParapetCap(int thickness, String height) {
    return 'Parapet $thickness cm (cap h=${height}m)';
  }

  @override
  String get stairShape => 'Shape';

  @override
  String get stairStraight => 'Straight';

  @override
  String get stairQuarterTurn => 'L-shaped';

  @override
  String get stairHalfTurn => 'U-shaped';

  @override
  String get stairSpiral => 'Spiral';

  @override
  String get stairSpiralOverlap => 'Overlapping spiral';

  @override
  String get stairWinders => 'Winder treads';

  @override
  String get stairWindersHelp =>
      'Replace the landing with winding treads. Automatically select the count and clear inner radius, targeting at least 23 cm on the line 30 cm from the narrow end. Code applicability depends on use and evacuation. Winders do not replace a landing required by flight rise.';

  @override
  String get stairWinderCorner => 'At corner';

  @override
  String get stairWinderCornerTread => 'Tread';

  @override
  String get stairWinderCornerRiser => 'Riser';

  @override
  String get stairWinderCornerHelp =>
      'Tread: one tread spans the outer corner. Riser: the boundary between two treads follows the angle bisector. Both layouts have a clear inner radius; supports and reinforcement require separate design.';

  @override
  String get stairWinderCount => 'Treads per 90°';

  @override
  String get stairWinderCountAuto => 'Automatic winder count';

  @override
  String get stairWinderRadiusAuto => 'Automatic winder radius';

  @override
  String get stairOverlapHelp =>
      'More than one revolution. Head clearance between overlapping parts accounts for concrete and finish thickness.';

  @override
  String get stairTurnLeft => 'Turn left';

  @override
  String get stairTurnRight => 'Turn right';

  @override
  String get stairPlaceHelp =>
      'Pick the outer corner of the first step, then point the ascent direction. Length and steps are calculated from the floor levels.';

  @override
  String get stairCode => 'Regulations';

  @override
  String get stairCodeBulgaria => 'Bulgaria · BG-2025.1';

  @override
  String get stairCodeGeometry => 'Geometry only';

  @override
  String get stairUse => 'Use';

  @override
  String get stairUsePrivate => 'Within a dwelling';

  @override
  String get stairUseCommon => 'New multifamily';

  @override
  String get stairUsePublic => 'Public building';

  @override
  String get stairUseAssembly => 'Public, over 200 people';

  @override
  String get stairUseOutdoor => 'New urban route';

  @override
  String get stairEvacuation => 'Evacuation';

  @override
  String get stairUnspecified => 'Unspecified';

  @override
  String get stairNoEvacuation => 'Not an escape stair';

  @override
  String get stairUpTo15 => 'Up to 15 people';

  @override
  String get stair16To50 => '16–50 people';

  @override
  String get stairOver50 => 'Over 50 people';

  @override
  String get stairRise => 'Total rise';

  @override
  String get stairFollowStoreys => 'From floor levels';

  @override
  String get stairHeightMode => 'Height';

  @override
  String get stairHeightManual => 'Manual';

  @override
  String get stairHeightModeHelp =>
      'From floor levels: calculate the rise from the specified start to the upper floor. Manual: enter the total rise; it stays fixed when floor levels change.';

  @override
  String get stairStartOffset => 'Start offset';

  @override
  String get stairStartOffsetHelp =>
      'Starting height relative to the floor level. 0 starts on the floor, positive values above it and negative values below it. Total rise is measured from this start.';

  @override
  String get stairUpperStorey => 'Upper floor';

  @override
  String get stairFloorHeight => 'Floor height';

  @override
  String get stairClearWidth => 'Clear width';

  @override
  String get stairRisers => 'Risers';

  @override
  String get stairRiser => 'Riser height';

  @override
  String get stairGoing => 'Going';

  @override
  String get stairLanding => 'Landing depth';

  @override
  String get stairInnerRadius => 'Clear inner radius';

  @override
  String get stairSweep => 'Turn angle';

  @override
  String get stairAutomatic => 'Auto';

  @override
  String get stairFit => 'Recalculate';

  @override
  String get stairFitHelp =>
      'Choose risers, going, width and inner radius for the selected profile. The existing height and direction are retained.';

  @override
  String get stairAdvanced => 'Dimensions';

  @override
  String get stairChecks => 'Checks';

  @override
  String get stairCheckPass => 'Pass';

  @override
  String get stairCheckError => 'Violation';

  @override
  String get stairCheckAdvice => 'Comfort advice';

  @override
  String get stairCheckReview => 'Not verified';

  @override
  String get stairDraft => 'Save as draft';

  @override
  String get stairDraftHelp =>
      'Drafts may contain violations and are drawn in red.';

  @override
  String get stairIncomplete =>
      'Geometric checks only. Headroom, handrails, finishes and the complete escape route require a project review.';

  @override
  String get stairCheckSlope => 'Flight slope';

  @override
  String get stairCheckFlightRise => 'Rise per flight';

  @override
  String get stairCheckInner30 => 'Going at 30 cm';

  @override
  String get stairCheckInner => 'Going at inner edge';

  @override
  String get stairCheckDiameter => 'Clear inner diameter';

  @override
  String get stairCheckComfort => 'Comfort · 2h + b';

  @override
  String get stairCheckCapacity => 'Escape capacity and fire class';

  @override
  String get stairCheckHeadroom => 'Headroom and floor opening';

  @override
  String get stairCheckHandrails => 'Guards and handrails';

  @override
  String get stairCheckFinishes => 'Nosings, tactile strips and finishes';

  @override
  String get stairCheckAccessibility => 'Accessible use of spiral treads';

  @override
  String get stairCheckScope => 'Additional applicable requirements';

  @override
  String get stairCheckVersion => 'Unrecognised rules version';

  @override
  String get stairCheckUpperStorey =>
      'Check upper level: missing floor or rise outside 0–30 m';

  @override
  String get stairRulesSources => 'Regulatory sources';

  @override
  String get stairFireSource => 'Fire safety · Iз-1971, consolidated 2025';

  @override
  String get stairAccessSource =>
      'Accessibility · РД-02-20-2/2021, Articles 18 and 55';

  @override
  String get stairClearDimensionsHelp =>
      'Use finished clear widths between limiting handrail projections. For a spiral, the inner radius starts at the limiting inner edge or handrail projection.';

  @override
  String get stairUnsupported =>
      'Invalid stair dimensions. Check the entered values.';

  @override
  String get stairLegacy =>
      'Schematic stair. Recalculate to convert it to a parametric stair.';

  @override
  String get stairCheckGroupSteps => 'Risers per group';

  @override
  String architectWallOvershootDetected(int distance) {
    return 'Wall overshoot: $distance cm';
  }

  @override
  String get architectWallOvershootTrim => 'Trim';

  @override
  String get architectWallOvershootDismiss => 'Keep';

  @override
  String architectWallOvershootTrimmed(int distance) {
    return 'Wall corner trimmed ($distance cm)';
  }

  @override
  String get architectWallOvershootTooltip =>
      'Trim protruding wall stub to corner';

  @override
  String get architectRadialJoin => 'Join';

  @override
  String get architectWallJoinTooltip => 'Join walls';

  @override
  String get architectWallJoinSelectSecond => 'Select second wall to join';

  @override
  String get architectWallJoinSuccess => 'Walls joined';

  @override
  String get architectWallJoinIncompatible => 'Walls cannot be joined';

  @override
  String get architectWallStraighten => 'Straighten';

  @override
  String get architectWallStraightened => 'Wall straightened';

  @override
  String get architectWallAlreadyStraight => 'Wall is already straight';

  @override
  String get stairRailing => 'Railing';

  @override
  String get stairSmartRailingHelp =>
      'Guard on open sides, handrail beside a full-height wall. Doors, windows and low walls keep the guard.';

  @override
  String get stairLabel => 'Label';

  @override
  String stairPlanStepsLabel(int count, String going, String riser) {
    return '${count}R $going/$riser cm';
  }

  @override
  String stairPlanRiseLabel(String height) {
    return 'H=$height m';
  }

  @override
  String get stairDetails => 'Detail';

  @override
  String get stairGuardHeight => 'Guard height';

  @override
  String get stairHandrailHeight => 'Handrail height';

  @override
  String get stairConcreteThickness => 'Concrete waist';

  @override
  String get stairFinishThickness => 'Finish';

  @override
  String get stairNosing => 'Nosing';

  @override
  String get stairDetailsHelp =>
      'Waist thickness is vertical. Drawing dimensions only; verify structural thickness, handrail clear width and the applicable regulations.';

  @override
  String get stairSection => 'Section';

  @override
  String get stairSectionHint =>
      'Pick two points in the plan to move and turn the section.';

  @override
  String get stairSectionReset => 'Reset section';

  @override
  String get stairSectionEmpty =>
      'The section misses the stair. Pick two new points in the plan.';

  @override
  String get stairSectionPlan => 'Section in plan';

  @override
  String get stairSectionCutHeight => 'Plan cut height';

  @override
  String get slabLayers => 'Layers';

  @override
  String get slabAssembly => 'Assembly';

  @override
  String get slabAbove => 'Above concrete';

  @override
  String get slabBelow => 'Below concrete';

  @override
  String get slabCore => 'Concrete';

  @override
  String get slabOffsetTab => 'Offset';

  @override
  String get slabFinishedFloorOffset => 'Finished floor offset';

  @override
  String get slabFinishedLevel => 'Finished level';

  @override
  String get slabBottomLevel => 'Bottom level';

  @override
  String get slabPreset => 'Load assembly';

  @override
  String get slabAllUsages => 'All uses';

  @override
  String get slabOnlyThis => 'Only this slab';

  @override
  String get slabShared => 'Edit shared type';

  @override
  String get slabSharedHelp =>
      'Saving updates every slab using this type. Choose Only this slab to detach a copy.';

  @override
  String get slabNewType => 'New assembly';

  @override
  String get slabLibrary => 'Personal library';

  @override
  String get slabLibrarySaved => 'Assembly saved to library.';

  @override
  String get slabSaveLibrary => 'Save to library';

  @override
  String get slabDeleteLibrary => 'Delete from library';

  @override
  String get slabLibraryDeleted => 'Assembly deleted from library.';

  @override
  String slabDeleteConfirm(String name) {
    return 'Delete \"$name\" from personal library?';
  }

  @override
  String get slabLibraryFailed => 'Could not save the library.';

  @override
  String get slabPresetHelp =>
      'Editable starting dimensions, not a calculation for this building. Foundation: waterproofing below concrete; ground floor: waterproofing above concrete. Cold attic: non-walkable insulation. Ceiling insulation: suspended lining. Roof and terrace presets include one slope field; junctions and drainage need separate detailing.';

  @override
  String get slabAddLayer => 'Add layer';

  @override
  String get slabEditLayer => 'Layer';

  @override
  String get slabMaterial => 'Material';

  @override
  String get slabRole => 'Function';

  @override
  String get slabThicknessMm => 'Thickness (mm)';

  @override
  String get slabSlope => 'Slope (%)';

  @override
  String get slabDirection => 'Fall direction';

  @override
  String get slabDirectionHelp =>
      'Tap two points in the plan preview, from high to low.';

  @override
  String get slabDirectionRequired => 'Set a fall direction in the preview.';

  @override
  String get slabInvalid =>
      'Check dimensions, names and slope. Only one upper layer may have a slope.';

  @override
  String get slabDuplicate => 'Duplicate layer';

  @override
  String get slabMoveUp => 'Move up';

  @override
  String get slabMoveDown => 'Move down';

  @override
  String get slabFinish => 'Finish';

  @override
  String get slabFinishTile => 'Tiles';

  @override
  String get slabFinishParquet => 'Parquet';

  @override
  String get slabFinishWet => 'Wet room';

  @override
  String get slabNaturalGround => 'Natural ground';

  @override
  String get buildingSections => 'Sections';

  @override
  String get buildingSection => 'Section';

  @override
  String get buildingSectionNew => 'New section';

  @override
  String get buildingSectionCut => 'Edit cut';

  @override
  String get buildingSectionHint =>
      'Set the cut line, then choose its viewing side.';

  @override
  String get buildingSectionEmpty => 'No elements intersect this cut.';

  @override
  String get slabDetail => 'Floor detail';

  @override
  String get slabDetailPick => 'Pick a slab, then place its labels.';

  @override
  String get slabDetailMove => 'Tap to place the labels.';

  @override
  String get slabDetailLost => 'Lost link';

  @override
  String get slabDetailReattach => 'Reattach';

  @override
  String get slabDetailHere => 'here';

  @override
  String get slabDetailSide => 'Flip labels';

  @override
  String get slabDetailRemove => 'Remove detail';

  @override
  String get slabSectionDelete => 'Delete section';

  @override
  String get slabMatConcrete => 'Reinforced concrete';

  @override
  String get slabMatAeratedConcrete => 'Aerated concrete';

  @override
  String get slabMatTimber => 'Timber / joists';

  @override
  String get slabPresetTimberJoist => 'Timber Joist Floor (Гредоред)';

  @override
  String get architectStructuralScheme => 'Structural Scheme';

  @override
  String get architectStructuralSchemeFlatSlab => 'Flat Slab (Beamless)';

  @override
  String get architectStructuralSchemeBeamAndSlab => 'Beam & Slab System';

  @override
  String get architectStructuralSchemeSandwichPanels => 'Sandwich Panels';

  @override
  String get architectStructuralSchemeRoundLogs => 'Round Timber Logs';

  @override
  String get architectStructuralSchemeStudFrame => 'Light Stud Frame';

  @override
  String get architectPerimeterBeamDepth => 'Perimeter Drop Beam Height';

  @override
  String get architectPerimeterBeamDepthHelp =>
      'Total depth of perimeter RC drop beams under the slab core';

  @override
  String get hatchPatternAeratedConcrete => 'Aerated concrete';

  @override
  String get slabMatTile => 'Tiles';

  @override
  String get slabMatTileAdhesive => 'Tile adhesive';

  @override
  String get slabMatParquet => 'Parquet';

  @override
  String get slabMatUnderlay => 'Parquet underlay';

  @override
  String get slabMatScreed => 'Cement screed';

  @override
  String get slabMatPeFoil => 'PE separating foil';

  @override
  String get slabMatXps => 'XPS';

  @override
  String get slabMatFloorInsulation => 'Rigid floor insulation';

  @override
  String get slabMatAcousticWool => 'Impact sound insulation';

  @override
  String get slabMatMineralWool => 'Mineral wool';

  @override
  String get slabMatRoofInsulation => 'Rigid roof insulation';

  @override
  String get slabMatWaterproofing => 'Waterproofing';

  @override
  String get slabMatVapourBarrier => 'Vapour control layer';

  @override
  String get slabMatBreathableMembrane => 'Breathable protection';

  @override
  String get slabMatGeotextile => 'Geotextile';

  @override
  String get slabMatGravel => 'Gravel ballast';

  @override
  String get slabMatBallast => 'Compacted aggregate';

  @override
  String get slabMatCompactedFill => 'Compacted fill';

  @override
  String get slabMatBlindingConcrete => 'Blinding concrete';

  @override
  String get slabMatPlaster => 'Ceiling plaster';

  @override
  String get slabMatProtectiveRender => 'Reinforced protective render';

  @override
  String get slabMatPlasterboard => 'Plasterboard lining';

  @override
  String get slabMatAdhesive => 'Insulation adhesive';

  @override
  String get slabMatCustom => 'Custom material';

  @override
  String get slabUseFoundation => 'Foundation slab';

  @override
  String get slabUseGround => 'Ground-bearing floor';

  @override
  String get slabUseBasement => 'Above basement';

  @override
  String get slabUseIntermediate => 'Intermediate floor';

  @override
  String get slabUseColdAttic => 'Below cold attic';

  @override
  String get slabUseInsulatedCeiling => 'Insulation below slab';

  @override
  String get slabUseWarmRoof => 'Warm flat roof';

  @override
  String get slabUseInvertedRoof => 'Inverted flat roof';

  @override
  String get slabUseTerrace => 'Terrace above heated space';

  @override
  String get slabRoleFinish => 'Finish';

  @override
  String get slabRoleAdhesive => 'Bonding';

  @override
  String get slabRoleScreed => 'Screed';

  @override
  String get slabRoleSeparation => 'Separation';

  @override
  String get slabRoleInsulation => 'Thermal insulation';

  @override
  String get slabRoleAcoustic => 'Sound insulation';

  @override
  String get slabRoleWaterproofing => 'Waterproofing';

  @override
  String get slabRoleVapourControl => 'Vapour control';

  @override
  String get slabRoleSlope => 'Slope';

  @override
  String get slabRoleCeiling => 'Ceiling finish';

  @override
  String get slabRoleBase => 'Base';

  @override
  String get slabRoleFill => 'Fill';

  @override
  String get slabRoleProtection => 'Protection';

  @override
  String get architectFacades => 'Elevations';

  @override
  String get architectFacade => 'Elevation';

  @override
  String get architectFacadeNew => 'New elevation';

  @override
  String get architectFacadeEdit => 'Edit marker';

  @override
  String get architectFacadeReverse => 'Reverse view';

  @override
  String get architectFacadePlan => 'Plan';

  @override
  String get architectFacadeStartHint =>
      'Choose the first marker point outside the building.';

  @override
  String get architectFacadeEndHint =>
      'Choose the second point, parallel to the facade.';

  @override
  String get architectFacadeSideHint =>
      'Tap on the building side to set the viewing direction.';

  @override
  String get architectFacadeEmpty =>
      'No building elements in this view. Check the marker span and direction.';

  @override
  String get architectNorth => 'North';

  @override
  String get architectNorthPlace => 'Place north';

  @override
  String get architectNorthHelp =>
      'Rotate the symbol to set north. Elevation names update automatically.';

  @override
  String get architectNorthAngle => 'Angle';

  @override
  String get architectNorthAngleHelp => 'Clockwise angle from plan-up (0°).';

  @override
  String get architectNorthInvalidAngle => 'Enter a valid angle.';

  @override
  String get architectNorthPositionHint => 'Choose the north symbol position.';

  @override
  String get architectNorthDirectionHint => 'Choose a point towards north.';

  @override
  String get architectNorthSymbolLetter => 'N';

  @override
  String get architectNorthTemplate => 'Template';

  @override
  String get architectNorthCompass => 'Compass';

  @override
  String get architectNorthArrow => 'Arrow';

  @override
  String get architectNorthDiamond => 'Diamond';

  @override
  String get architectFacadeNorth => 'North';

  @override
  String get architectFacadeNorthEast => 'Northeast';

  @override
  String get architectFacadeEast => 'East';

  @override
  String get architectFacadeSouthEast => 'Southeast';

  @override
  String get architectFacadeSouth => 'South';

  @override
  String get architectFacadeSouthWest => 'Southwest';

  @override
  String get architectFacadeWest => 'West';

  @override
  String get architectFacadeNorthWest => 'Northwest';

  @override
  String get architectToolRoof => 'Roof';

  @override
  String get architectRoofs => 'Roofs';

  @override
  String get architectRoofPlane => 'Roof plane';

  @override
  String get architectRoofDrawRect => 'Rect';

  @override
  String get architectRoofDrawPoly => 'Poly';

  @override
  String get architectRoofAuto => 'Auto roof';

  @override
  String get architectRoofAutoGable => 'Gable';

  @override
  String get architectRoofAutoHip => 'Hip';

  @override
  String get architectRoofAutoShed => 'Shed';

  @override
  String get architectRoofAutoFlat => 'Flat';

  @override
  String architectRoofAutoCreated(int count) {
    return 'Generated $count roof planes';
  }

  @override
  String get architectRoofAutoNoWalls =>
      'Draw exterior walls first to generate an automatic roof.';

  @override
  String get architectRoofSlope => 'Slope';

  @override
  String get architectRoofOverhang => 'Eaves';

  @override
  String get architectRoofManualSupport => 'Manual support position';

  @override
  String get architectRoofSupportDistance => 'From eaves';

  @override
  String get architectRoofManualSupportHelp =>
      'Horizontal distance from the eaves edge to the centre of the ring beam and wall plate. Uncheck to follow the supporting wall automatically.';

  @override
  String get architectRoofSupportDistanceInvalid =>
      'Enter a distance within the roof plane.';

  @override
  String get architectRoofBaseElev => 'Eaves Z';

  @override
  String get architectRoofRidgeElev => 'Ridge Z';

  @override
  String get architectRoofSwitchEaves => 'Next eaves';

  @override
  String get architectRoofSwitchEavesTooltip =>
      'Switch which edge is the lower eaves edge (or tap an edge on canvas)';

  @override
  String get architectRoofLayers => 'Layers & Timber';

  @override
  String get architectRoofLayersShort => 'Structure';

  @override
  String get architectRoofPresetPitchedTiles => 'Timber roof with clay tiles';

  @override
  String get architectRoofPresetWarmPitched => 'Insulated warm pitched roof';

  @override
  String get architectRoofPresetStandingSeam => 'Standing seam metal roof';

  @override
  String get architectRoofPresetFlatWarm => 'Warm flat RC roof';

  @override
  String get architectRoofPresetCustom => 'Custom roof assembly';

  @override
  String get architectRoofRoleCovering => 'Covering';

  @override
  String get architectRoofRoleBattens => 'Battens';

  @override
  String get architectRoofRoleCounterBattens => 'Counter-battens';

  @override
  String get architectRoofRoleUnderlayment => 'Breathable membrane';

  @override
  String get architectRoofRoleBoarding => 'Boarding / sheathing';

  @override
  String get architectRoofRoleRafters => 'Rafters';

  @override
  String get architectRoofRoleInsulation => 'Thermal insulation';

  @override
  String get architectRoofRoleVapourBarrier => 'Vapour barrier';

  @override
  String get architectRoofRoleStructure => 'Structural deck';

  @override
  String get architectRoofRoleInterior => 'Ceiling lining';

  @override
  String get architectRoofMatClayTiles => 'Clay roof tiles';

  @override
  String get architectRoofMatConcreteTiles => 'Concrete tiles';

  @override
  String get architectRoofMatMetalSeam => 'Standing seam metal';

  @override
  String get architectRoofMatBitumenShingles => 'Bitumen shingles';

  @override
  String get architectRoofMatTimberBoarding => 'Timber boarding';

  @override
  String get architectRoofMatOsb => 'OSB sheathing';

  @override
  String get architectRoofMatBreathableMembrane => 'Breathable membrane';

  @override
  String get architectRoofMatVapourBarrier => 'Vapour barrier foil';

  @override
  String get architectRoofMatMineralWool => 'Mineral wool';

  @override
  String get architectRoofMatXps => 'XPS insulation';

  @override
  String get architectRoofMatWaterproofing => 'Waterproofing membrane';

  @override
  String get architectRoofMatSlopeScreed => 'Slope screed';

  @override
  String get architectRoofMatRcSlab => 'Reinforced concrete';

  @override
  String get architectRoofMatPlasterboard => 'Gypsum plasterboard';

  @override
  String get architectRoofTimberSection => 'Timber carpentry & framing';

  @override
  String get architectRoofBattensLabel => 'Battens';

  @override
  String get architectRoofCounterBattensLabel => 'Counter-battens';

  @override
  String get architectRoofRaftersLabel => 'Rafters';

  @override
  String get architectRoofWallPlateLabel => 'Wall plate (Mauerlat)';

  @override
  String get architectRoofRidgePurlinLabel => 'Ridge purlin';

  @override
  String get architectRoofFasciaLabel => 'Fascia board at eaves';

  @override
  String get architectRoofEavesCutLabel => 'Eaves cut style';

  @override
  String get architectRoofEavesCutPlumb => 'Vertical (plumb)';

  @override
  String get architectRoofEavesCutSquare => 'Square to slope';

  @override
  String get architectRoofEavesCutBox => 'Boxed soffit';

  @override
  String get architectRoofStepLabel => 'Step';

  @override
  String get architectRoofHintStart =>
      'Hold and drag to pick first roof corner, or use Auto roof.';

  @override
  String architectRoofHintNext(int count) {
    return 'Pick next corner ($count pts). Tap Finish to close.';
  }

  @override
  String get architectRoofSectionDetailTitle => 'Roof assembly';

  @override
  String get architectSectionStartHint => 'Choose the start of the cut.';

  @override
  String get architectViewEndHint => 'Set the end using the alignment guides.';

  @override
  String get architectViewDirectionHint =>
      'Choose the viewing side and click the far boundary.';

  @override
  String architectSectionNumber(int number) {
    return 'Section $number';
  }

  @override
  String architectSectionTitle(String marker) {
    return 'Section $marker-$marker';
  }

  @override
  String get architectManageViews => 'Manage views';

  @override
  String get architectViewDrawingEmpty =>
      'Choose or create a view from the menu.';

  @override
  String get architectOpeningClearance => 'Opening clearance';

  @override
  String architectOpeningModularSnap(int step) {
    return 'Modular step ($step cm)';
  }

  @override
  String get architectRoofSetEavesHere => 'Eaves here';

  @override
  String get architectRoofSetEavesHereTooltip =>
      'Set the selected roof edge as the lower eaves edge (slope rises from here)';

  @override
  String get architectRoofFlipSlope => 'Flip 180°';

  @override
  String get architectRoofFlipSlopeTooltip =>
      'Reverse the roof slope direction by 180°';

  @override
  String get architectRoofDirection => 'Direction';

  @override
  String get architectRoofDirectionTooltip =>
      'Drainage direction and eaves edge';

  @override
  String get architectRoofRotateSlope => 'Next edge';

  @override
  String get architectRoofRotateSlopeTooltip =>
      'Set the next roof edge as the eaves';

  @override
  String get architectRoofAttachToWalls => 'Attach to wall top';

  @override
  String get architectRoofAttachToWallsSubtitle =>
      'Auto-align roof structure to highest supporting walls with constructive eaves detail';

  @override
  String get architectRoofAlignOnce => 'Align to walls';

  @override
  String get architectRoofAlignOnceHelp =>
      'Set the roof height once from the supporting walls. Manual moves keep their saved height.';

  @override
  String get architectRoofRingBeamLabel => '10 cm concrete ring beam';

  @override
  String get architectRoofMetalFlashingLabel => 'Metal flashing (drip edge)';

  @override
  String get architectRoofMoveVerticalAction => 'Move up / down';

  @override
  String get architectRoofSnapToWallsAction => 'Snap to walls';

  @override
  String get architectRoofPropertiesAction => 'Properties';

  @override
  String get architectRoofPlan => 'Roof Lines';

  @override
  String get architectAddRoofPlan => 'Add Roof Lines';

  @override
  String get architectRoofPlanUnderlay => 'Perimeter wall underlay';

  @override
  String get architectRoofPlanSubtitle =>
      'Top-level roof plan with dashed perimeter wall lines';

  @override
  String get architectSitePlan => 'Site Plan';

  @override
  String get architectSiteUnderlay => 'Underlay';

  @override
  String get architectSiteHideFromPlan => 'Hide from site plan';

  @override
  String get architectSitePickVisibleCad => 'Pick objects to hide';

  @override
  String get architectSitePickHiddenCad => 'Pick objects to restore';

  @override
  String architectSiteCadSelectionCount(int count) {
    return 'Selected $count';
  }

  @override
  String get architectSiteShowHiddenCad => 'Show hidden';

  @override
  String get architectSiteNextCadEntity => 'Next object';

  @override
  String get architectSiteRestoreCad => 'Restore';

  @override
  String get architectSiteHideCad => 'Hide';

  @override
  String get architectSiteRasterReady => 'Underlay placed';

  @override
  String get architectSiteAlign => 'Align';

  @override
  String get architectSiteAlignmentDone => 'Alignment applied';

  @override
  String get architectSiteParcel => 'Parcel';

  @override
  String get architectSiteSetback => 'Setback line';

  @override
  String get architectSiteSelectLine => 'Pick an underlay line';

  @override
  String get architectSiteTwoPoints => 'Two points';

  @override
  String get architectSiteNextLine => 'Next line';

  @override
  String get architectSiteFloorPreview => 'On the floor plan';

  @override
  String get architectSiteFlip => 'Flip';

  @override
  String get architectSiteHorizontal => 'Horizontal';

  @override
  String get architectSiteVertical => 'Vertical';

  @override
  String get architectSiteParcelTrace => 'Pick the parcel vertices';

  @override
  String get architectSiteParcelPointMode => 'Points';

  @override
  String get architectSiteParcelSideMode => 'Outline';

  @override
  String get architectSiteParcelEdit => 'Pick a vertex to move';

  @override
  String get architectSiteParcelMoveVertex => 'Pick the new vertex position';

  @override
  String get architectSiteParcelClose => 'Close';

  @override
  String get architectSiteParcelInvalid => 'The boundary or setback is invalid';

  @override
  String get architectSitePickBoundary => 'Pick a parcel side';

  @override
  String get architectSiteParcelConnectSide => 'Pick a connected side';

  @override
  String get architectSiteParcelConfirmSide => 'Confirm side';

  @override
  String get architectSiteParcelRejectSide => 'Discard selection';

  @override
  String get architectSiteParcelSideDoesNotFit =>
      'Side doesn\'t fit the boundary';

  @override
  String get architectSiteInvalidSetback =>
      'The line does not fit inside the parcel';

  @override
  String get architectSiteBuildingOutside =>
      'Building extends outside the parcel';

  @override
  String architectSiteParcelArea(String area) {
    return 'Area $area m²';
  }

  @override
  String get architectSiteParcelCalibrationHint =>
      'Check the scale before tracing a scanned underlay';

  @override
  String get architectSitePlanSubtitle =>
      'Terrain, contours, landscaping and building footprint';

  @override
  String get architectStoreySiteAuto =>
      'System-managed plan for terrain, site contours and landscaping.';

  @override
  String architectRoofLowerLevelBadge(String level) {
    return 'Level $level';
  }

  @override
  String get architectRoofDrawMultiPitch => 'Multi-pitch';

  @override
  String get architectRoofDrawMansard => 'Mansard';

  @override
  String get architectRoofIsMansard => 'Mansard (Gambrel)';

  @override
  String get architectRoofMakeMansard => 'Make Mansard';

  @override
  String get architectRoofUpperSlope => 'Upper slope';

  @override
  String get architectRoofBreakDistance => 'Knuckle';

  @override
  String get architectRoofMansardKnuckleTooltip =>
      'Drag to adjust the Mansard knuckle line';

  @override
  String get architectRoofKnucklePurlin => 'Mansard purlin';

  @override
  String get architectRoofSnap45Degrees => '45° Hip / Ridge';

  @override
  String get architectRoofLinkedSlopes => 'Linked slopes';

  @override
  String get architectRoofLinkedSlopesTooltip =>
      'All roof planes in this group share the same slope and eaves height';

  @override
  String get architectRoofIndependentSlope => 'Independent slope';

  @override
  String get architectRoofIndependentSlopeTooltip =>
      'This roof plane has an independent slope (unlocked from group)';

  @override
  String get architectRoofToggleSlopeLockTooltip =>
      'Toggle linked group slope vs independent slope';

  @override
  String get architectRoofMatchRidge => 'Match ridge';

  @override
  String get architectRoofMatchRidgeTooltip =>
      'Adjust slope to match the ridge height of adjacent roofs';

  @override
  String architectRoofRidgeHeightMatched(String degrees, String height) {
    return 'Slope adjusted to $degrees° to match ridge height ${height}m';
  }

  @override
  String architectRoofSnapHipAngle(String angle) {
    return '$angle° Hip / Valley';
  }

  @override
  String get architectRoofSnapHipIntersection => 'Hip intersection (45°)';

  @override
  String get architectRoofSnapCornerHipIntersection =>
      'Corner hip intersection (45°)';

  @override
  String get architectRoofSnapPerpToCorner => 'Perpendicular to inner corner';

  @override
  String get architectRoofSnapRidgeAlignment => 'Ridge / edge alignment';

  @override
  String get cad3dOrbit => 'Orbit';

  @override
  String get cad3dPan => 'Pan';

  @override
  String get cad3dWalk => 'Walk';

  @override
  String get cad3dFirstPoint => 'First point';

  @override
  String get cad3dSecondPoint => 'Second point';

  @override
  String get cad3dNativeDepthOn => 'Accelerated 3D';

  @override
  String get cad3dNativeDepthOff => 'Compatibility mode';

  @override
  String get cad3dShadingSmooth => 'Shaded';

  @override
  String get cad3dShadingFlat => 'Flat';

  @override
  String get cad3dShadingXray => 'Transparent';

  @override
  String get cad3dCamera => 'View';

  @override
  String get cad3dInvertY => 'Invert vertical look';

  @override
  String get cad3dViewIsometric => 'Isometric';

  @override
  String get cad3dViewTop => 'Top';

  @override
  String get cad3dViewFront => 'Front';

  @override
  String get cad3dViewRight => 'Right';

  @override
  String get cad3dViewBottom => 'Bottom';

  @override
  String get cad3dViewBack => 'Back';

  @override
  String get cad3dThemeBlueprint => 'Blueprint';

  @override
  String get cad3dThemeStudio => 'Studio';

  @override
  String get cad3dThemeBlack => 'Black';

  @override
  String get cad3dThemeWhite => 'White';

  @override
  String get architectProjectionInvalid =>
      'The element does not fit. Check the opening, host and clearances.';

  @override
  String get architectProjectionLeft => 'Left';

  @override
  String get architectProjectionRight => 'Right';

  @override
  String get architectProjectionHead => 'To slab';

  @override
  String get architectProjectionHorizontal => 'Move sideways';

  @override
  String get architectProjectionAlignSill => 'Align sills';

  @override
  String get architectProjectionAlignHead => 'Align heads';

  @override
  String get architectProjectionAlignLeft => 'Align left edges';

  @override
  String get architectProjectionAlignRight => 'Align right edges';

  @override
  String get architectDistancePrecision => 'Decimal places';

  @override
  String get architectWizardExample => 'Example:';

  @override
  String get architectWizardStoreysShort => 'Storeys';

  @override
  String get architectWizardElevation => 'Elevation';

  @override
  String get architectWizardHeight => 'H=';

  @override
  String get architectWizardStoreyHeightHelp =>
      'Height to the next storey, measured from finished floor to finished floor. A basement height change moves that level and any levels below it. A change at or above project zero moves the levels above. Floor finishes and ceilings affect clear height separately.';

  @override
  String get architectWizardAddBasement => 'Add Basement';

  @override
  String get architectWizardRemoveBasement => 'Remove lowest basement';

  @override
  String get architectWizardElevationHelp =>
      'Finished floor elevation relative to project zero. Editing an elevation keeps the other levels in place and adjusts the adjacent heights.';

  @override
  String get architectWizardInvalidLevel => 'Check the levels and heights.';

  @override
  String get architectWizardCreateShort => 'Create';

  @override
  String get architectWizardHeightReference =>
      'finished floor → finished floor';

  @override
  String architectWallConcreteCode(String thickness) {
    return 'RC $thickness';
  }

  @override
  String architectWallParapetCode(String thickness) {
    return 'P $thickness';
  }

  @override
  String architectWallTypeThicknessHint(String name, String thickness) {
    return '$name · $thickness cm';
  }

  @override
  String get architectWallQuickCore => 'Core';

  @override
  String get architectWallQuickInsulation => 'Insulation';

  @override
  String get architectWallInvalidThickness => 'Enter a valid thickness.';

  @override
  String get architectWallQuickThickness => 'Thickness';

  @override
  String get wallTypesTitle => 'Wall types';

  @override
  String get wallNewType => 'New type';

  @override
  String get wallCompositionName => 'Name';

  @override
  String get wallLocation => 'Use';

  @override
  String get wallExterior => 'Exterior';

  @override
  String get wallInterior => 'Interior';

  @override
  String get wallLayerCore => 'Core';

  @override
  String get wallLayerInsulation => 'Insulation';

  @override
  String get wallLayerFinish => 'Finish';

  @override
  String get wallLayerRole => 'Layer role';

  @override
  String get wallLayerAdd => 'Add layer';

  @override
  String get wallLayerUp => 'Move up';

  @override
  String get wallLayerDown => 'Move down';

  @override
  String get wallLayerOutsideInside => 'Outside → inside';

  @override
  String get wallLayerSides => 'A → B';

  @override
  String get wallLayerInvalid =>
      'Use positive thicknesses and a continuous core.';

  @override
  String get wallSelectedScope => 'Selected walls only';

  @override
  String wallTypeApply(int count) {
    return 'Apply to type ($count)';
  }

  @override
  String get wallTypeReplacement => 'Replace with';

  @override
  String wallTypeDeleteConfirm(String name) {
    return 'Delete custom wall type \"$name\"?';
  }

  @override
  String get wallTypeDeleted => 'Wall type deleted.';

  @override
  String get wallTypeInUse =>
      'Select a replacement for the walls using this type.';

  @override
  String get wallCompositionAction => 'Construction';

  @override
  String get wallManageTypes => 'Manage types';

  @override
  String get wallMaterialPlaster => 'Plaster';

  @override
  String get wallMaterialRender => 'Facade render';

  @override
  String get wallMaterialBoard => 'Plasterboard';

  @override
  String get wallMaterialStone => 'Stone';

  @override
  String get wallPlinth => 'Plinth';

  @override
  String get wallPlinthFinish => 'Finish';

  @override
  String get wallPlinthBase => 'Base elevation (m)';

  @override
  String get wallPlinthBaseHelp =>
      'Project elevation of the bottom edge; H is measured upwards.';

  @override
  String get wallAdvanced => 'More';

  @override
  String get wallTypeCopy => 'Copy type';

  @override
  String get wallMixedValue => 'Mixed';

  @override
  String get wallArc => 'Arc wall';

  @override
  String get architectChordDistance => 'Distance to chord';

  @override
  String get wallArcSagitta => 'Rise';

  @override
  String get wallArcSagittaHelp =>
      'Distance from the chord midpoint to the arc midpoint along the reference line. Enter 0 to straighten.';

  @override
  String get wallArcDimensionHelp =>
      'Tap to change the rise or radius. The start and end stay fixed.';

  @override
  String get wallArcInvalidDimension =>
      'Invalid dimension for this wall or its openings.';

  @override
  String get wallArcPickEnd => 'Pick the end of the arc';

  @override
  String get wallArcConfirmChord =>
      'Confirm the length, then set h and direction';

  @override
  String get wallArcPickThrough => 'Set h and arc direction';

  @override
  String get wallArcInvalidRadius => 'Radius is too small for this wall.';

  @override
  String get wallArcPickStart => 'Pick the start of the arc';

  @override
  String get wallArcFlipDirection => 'Flip curve';

  @override
  String get wallArcFlipDirectionTooltip =>
      'Reverse curve direction to the opposite side';

  @override
  String get wallPlinthEnabled => 'Enabled';

  @override
  String get wallArcMode => 'Arc';

  @override
  String get architectZonePresets => 'Zone presets';

  @override
  String get architectZoneManualHelp =>
      'Manual: edit points and edges. Clear to detect the room from its walls again.';

  @override
  String get architectZoneBoundaryOpen =>
      'No enclosed room found. Check the walls for gaps.';

  @override
  String get architectZoneCrossingRepairHint =>
      'Crossings will be corrected when the zone is closed.';

  @override
  String get architectZoneBoundaryRepaired => 'Boundary crossings corrected.';

  @override
  String get architectSheets => 'Sheets';

  @override
  String get architectModel => 'Model';

  @override
  String get architectSheetName => 'Sheet';

  @override
  String get architectSheetPlan => 'Plan';

  @override
  String get architectSheetAdd => 'Add sheet';

  @override
  String get architectSheetProperties => 'Sheet properties';

  @override
  String get architectSheetPlace => 'Place view';

  @override
  String get architectSheetEdit => 'Properties';

  @override
  String get architectSheetDuplicate => 'Duplicate';

  @override
  String get architectSheetDelete => 'Delete';

  @override
  String get architectSheetLock => 'Lock';

  @override
  String get architectSheetUnlock => 'Unlock';

  @override
  String get architectSheetTemplate => 'Title block';

  @override
  String get architectDossier => 'Project dossier';

  @override
  String get architectDossierObjectName => 'Project name';

  @override
  String get architectDossierClient => 'Client';

  @override
  String get architectDossierLocation => 'Site address';

  @override
  String get architectDossierYear => 'Year';

  @override
  String get architectDossierDisciplines => 'Disciplines';

  @override
  String get architectDossierClientEmail => 'Client email';

  @override
  String get architectDossierClientPhone => 'Client phone';

  @override
  String get architectDossierProjectNumber => 'Project number';

  @override
  String get architectDossierStudio => 'Studio / architect';

  @override
  String get architectDossierStudioDetails => 'Studio contacts';

  @override
  String get architectDossierLogo => 'Logo';

  @override
  String get architectDossierLogoHint =>
      'Import a dark logo on a light or transparent background (PNG or JPG). It prints in black.';

  @override
  String get architectDossierRemoveLogo => 'Remove logo';

  @override
  String get architectDossierInvalidLogo =>
      'This image has no usable dark artwork or could not be opened.';

  @override
  String get architectTitleBlockClassic => 'Classic';

  @override
  String get architectTitleBlockIso => 'International · ISO 7200';

  @override
  String get architectTitleBlockUs => 'United States · NCS';

  @override
  String get architectTitleBlockChina => 'China · GB/T 50001';

  @override
  String get architectTitleBlockBulgaria => 'Bulgaria · Design project';

  @override
  String get architectTitleBlockIsoDescription =>
      'Document ID, issue date, creator and approver.';

  @override
  String get architectTitleBlockUsDescription =>
      'Project and sheet IDs, issue data and professional seal.';

  @override
  String get architectTitleBlockChinaDescription =>
      'Project, subproject, design stage and a separate signature column. Paper labels are in Chinese.';

  @override
  String get architectTitleBlockBulgariaDescription =>
      'Client, site, discipline, design stage, signature and seal.';

  @override
  String get architectTitleEditLayout => 'Edit layout';

  @override
  String get architectTitleSeal => 'Professional seal';

  @override
  String get architectTitleDrawing => 'Drawing title';

  @override
  String get architectTitleSheetNumber => 'Sheet no.';

  @override
  String get architectTitleSubproject => 'Subproject';

  @override
  String get architectTitleDiscipline => 'Discipline';

  @override
  String get architectTitlePhase => 'Design stage';

  @override
  String get architectTitleRevision => 'Revision';

  @override
  String get architectTitleDocumentOwner => 'Document owner';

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
  String get architectTitleDocumentId => 'Document ID';

  @override
  String get architectTitleDocumentType => 'Document type';

  @override
  String get architectTitleProjectLead => 'Project lead';

  @override
  String get architectTitleDisciplineLead => 'Discipline lead';

  @override
  String get architectTitleChecker => 'Checked by';

  @override
  String get architectTitleReviewer => 'Reviewed by';

  @override
  String get architectTitleApprover => 'Approved by';

  @override
  String get architectTitleSignerName => 'Full name';

  @override
  String get architectTitleSignature => 'Signature';

  @override
  String get architectTitleShowCaption => 'Show field label';

  @override
  String get architectTitleBold => 'Bold text';

  @override
  String get architectSheetExport => 'Export PDF';

  @override
  String get architectExportTitle => 'Export';

  @override
  String get architectExportDxfViews => 'DXF drawings';

  @override
  String get architectExportDxfSheets => 'DXF sheets';

  @override
  String get architectExportIfc => 'IFC model';

  @override
  String get architectExportChooseViews => 'Select drawings';

  @override
  String get architectExportIfcSchema => 'IFC version';

  @override
  String get architectExportRun => 'Export';

  @override
  String get architectExportPreparing => 'Preparing…';

  @override
  String get architectExportFailed =>
      'Export did not complete. Check geometry and the selected sources.';

  @override
  String get architectExportFileNotSaved => 'File not saved';

  @override
  String get architectExportFileInUse =>
      'Another program is using this file. Close it and export again, or save under a different name.';

  @override
  String get architectExportSaveHelp =>
      'Check whether the file is open and whether you can write to the destination. Try a different name or folder.';

  @override
  String get architectExportComplete => 'Export is ready.';

  @override
  String get architectExportIfcHint =>
      'IFC retains BIM classes and materials. Editability also depends on the Revit or Archicad import settings.';

  @override
  String architectExportIfcReport(int parametric, int fallback) {
    return 'Parametric: $parametric. Geometric: $fallback.';
  }

  @override
  String get architectExportFallback =>
      'Exact geometry; editability depends on the importer.';

  @override
  String get architectExportProxy =>
      'Component without a specialized IFC class.';

  @override
  String get architectExportSurfaceFallback =>
      'Surface representation without a closed volume.';

  @override
  String get architectExportMissingGeometry =>
      'No geometric body. Element properties have been retained.';

  @override
  String get architectExportUnhostedOpening =>
      'Opening without a slab to cut. Its boundary and properties have been retained.';

  @override
  String architectExportElementFailed(String elementId) {
    return 'Invalid geometry in element $elementId.';
  }

  @override
  String get architectExportReport => 'Report';

  @override
  String get architectExportSave => 'Save';

  @override
  String get architectSheetPrint => 'Print';

  @override
  String get architectSheetPrintFailed =>
      'Printing did not complete. Check the printer settings and try again.';

  @override
  String get architectSheetMissingSource =>
      'Missing source. Relink or remove this drawing before export.';

  @override
  String get architectSheetMixedScales => 'Various';

  @override
  String get architectSheetFormat => 'Format';

  @override
  String get architectSheetCustom => 'Custom';

  @override
  String get architectSheetWidth => 'Width (mm)';

  @override
  String get architectSheetHeight => 'Height (mm)';

  @override
  String get architectSheetMargin => 'Margin (mm)';

  @override
  String get architectSheetNumber => 'Number';

  @override
  String get architectSheetAuthor => 'Author';

  @override
  String get architectSheetDate => 'Date';

  @override
  String get architectSheetNameField => 'Name';

  @override
  String get architectSheetSave => 'Save';

  @override
  String get architectSheetCancel => 'Cancel';

  @override
  String get architectSheetScale => 'Scale';

  @override
  String get architectSheetX => 'X (mm)';

  @override
  String get architectSheetY => 'Y (mm)';

  @override
  String get architectSheetAnchorX => 'Source X';

  @override
  String get architectSheetAnchorY => 'Source Y';

  @override
  String get architectSheetRotation => 'Rotation (°)';

  @override
  String get architectSheetTitle => 'Show title';

  @override
  String get architectSheetSource => 'Source';

  @override
  String get architectSheetAlign => 'Align';

  @override
  String get architectSheetLeft => 'Left';

  @override
  String get architectSheetRight => 'Right';

  @override
  String get architectSheetTop => 'Top';

  @override
  String get architectSheetBottom => 'Bottom';

  @override
  String get architectSheetSelect => 'Select sheets in export order';

  @override
  String get architectSheetInvalid =>
      'Enter valid positive sizes and keep the margin inside the sheet.';

  @override
  String get architectSheetExportFailed => 'PDF export failed.';

  @override
  String get architectSheetNoViews => 'No views available.';

  @override
  String get architectSheetAddCell => 'Add cell';

  @override
  String get architectSheetField => 'Field';

  @override
  String get architectSheetBorder => 'Border';

  @override
  String get architectSheetText => 'Text';

  @override
  String get architectSheetPlacementTextHint =>
      'Sizes are in millimetres at 1:50 and scale with the drawing. Reset a size to use the project profile.';

  @override
  String get architectSheetProject => 'Project';

  @override
  String get architectSheetDrawing => 'Drawing';

  @override
  String get architectPrintPreview => 'Print preview';

  @override
  String get architectAnnotationSettings => 'Annotations';

  @override
  String get architectAnnotationSize => 'Size on paper (mm)';

  @override
  String get architectAnnotationReset => 'Use profile';

  @override
  String get architectAnnotationProfile => 'Profile';

  @override
  String get architectAnnotationElement => 'Individual annotation';

  @override
  String get architectAnnotationOrdinary => 'Labels';

  @override
  String get architectAnnotationDimension => 'Dimensions';

  @override
  String get architectAnnotationArea => 'Areas';

  @override
  String get architectAnnotationRoomName => 'Room names';

  @override
  String get architectAnnotationTitle => 'Titles';

  @override
  String get architectAnnotationTable => 'Tables';

  @override
  String get architectAnnotationSymbol => 'Symbols';

  @override
  String get architectAnnotationAxis => 'Grid axes';

  @override
  String get architectAnnotationSection => 'Sections & elevations';

  @override
  String get architectAnnotationOpening => 'Doors & windows';

  @override
  String get architectAnnotationSite => 'Survey levels';

  @override
  String get architectAnnotationSiteAxes => 'Site axes';

  @override
  String get architectAnnotationLeaderNotes => 'Leader notes';

  @override
  String get architectAnnotationProjectLevels => 'Project levels';

  @override
  String get architectAnnotationContourLevels => 'Contour levels';

  @override
  String get architectSheetSiteClearances => 'Setback distances';

  @override
  String get architectSheetFacadeLines => 'Façade lines';

  @override
  String get architectSheetParcelArea => 'Parcel area';

  @override
  String architectSiteHoleLevel(String level) {
    return 'HOLE $level';
  }

  @override
  String architectSiteProposedLevel(String level) {
    return 'PROP. $level';
  }

  @override
  String architectSiteExistingLevel(String level) {
    return 'EXIST. $level';
  }

  @override
  String architectSiteMajorContourLevel(String level) {
    return '$level [M]';
  }

  @override
  String get architectAnnotationRooms => 'Rooms (No., name, m²)';

  @override
  String get architectSettingsTabGeneral => 'General';

  @override
  String get architectSettingsTabFonts => 'Text at 1:50';

  @override
  String get architectLayoutFonts => 'Text sizes at 1:50';

  @override
  String get architectLayoutFontsResetScale => 'Reset scale';

  @override
  String get architectLayoutFontsResetAll => 'Reset all';

  @override
  String get architectSheetVisibility => 'Visibility';

  @override
  String get architectSheetAxes => 'Axes';

  @override
  String get architectSheetZones => 'Zones';

  @override
  String get architectSheetDimensions => 'Dimensions';

  @override
  String get architectSheetAnnotations => 'Text';

  @override
  String get architectSheetMarkers => 'Markers';

  @override
  String get architectSheetEmpty =>
      'Create a sheet, then place a plan, section or elevation.';

  @override
  String get architectSheetSaveView => 'Save view';

  @override
  String get architectSheetTemplateName => 'Template name';

  @override
  String architectAreaWithUnit(String unit) {
    return 'Area ($unit²)';
  }

  @override
  String get architectSheetTemplateOverflow =>
      'Title block text exceeds its cell. Enlarge the cell before export.';

  @override
  String get snapMidpointAlignment => 'Align to midpoint';

  @override
  String get architectComponentLibraryTitle => 'Library';

  @override
  String get architectComponentStudioTitle => 'Component Studio';

  @override
  String get architectComponentStudioBtn => 'Code';

  @override
  String get architectCategorySanitary => 'Sanitary';

  @override
  String get architectCategoryFurniture => 'Furniture';

  @override
  String get architectCategoryKitchen => 'Kitchen';

  @override
  String get architectCategoryStorage => 'Storage';

  @override
  String get architectCategoryOffice => 'Office';

  @override
  String get architectCategoryEquipment => 'Equipment';

  @override
  String get architectCategoryLighting => 'Lighting';

  @override
  String get architectCategoryOutdoor => 'Outdoor';

  @override
  String get architectComponentRotateBtn => 'Rotate 90° (R)';

  @override
  String get architectComponentSavedMsg => 'Component saved to custom library!';

  @override
  String get architectComponentDelete => 'Delete from library';

  @override
  String get architectComponentDeleted => 'Component deleted from library';

  @override
  String architectComponentDeleteConfirm(String name) {
    return 'Delete \"$name\" from library?';
  }

  @override
  String get architectComponentCompileBtn => 'Preview';

  @override
  String get architectComponentSaveBtn => 'Save';

  @override
  String get architectComponentTemplateHint => 'Select template...';

  @override
  String get architectComponentExportDartTooltip =>
      'Export Dart class to clipboard';

  @override
  String get architectComponentExportDartMsg =>
      'Dart code copied to clipboard!';

  @override
  String get architect2dPlanSymbol => '2D Plan Symbol';

  @override
  String get architect3dSolidMesh => '3D Solid Mesh';

  @override
  String get architectPlacementModeWall => 'Wall Attached';

  @override
  String get architectPlacementModeFree => 'Free Standing';

  @override
  String get architectLayerFurniture => 'Furniture & Interior';

  @override
  String get architectComponentNoItems => 'No items found';

  @override
  String get architectFurnishing => 'Furnishing';

  @override
  String get architectLibrary => 'Library';

  @override
  String get architectLibraryAll => 'All';

  @override
  String get architectLibrarySourceAll => 'All sources';

  @override
  String get architectLibraryBuiltIn => 'Built-in';

  @override
  String get architectLibraryCustom => 'My objects';

  @override
  String get architectLibraryImport => 'Import JSON';

  @override
  String get architectLibraryImportHelp =>
      'Import a parametric object (.json) with dimensions in metres. Preview and save it in the studio.';

  @override
  String get architectLibraryImportError => 'The object could not be imported.';

  @override
  String get architectComponentInvalid =>
      'Check the object code, dimensions and supported shapes.';

  @override
  String get architectComponentCustomName => 'Custom object';

  @override
  String get architectComponentCode => 'Code';

  @override
  String get architectComponentPreview => 'Preview';

  @override
  String get architectComponentLockRatio => 'Lock X:Y:Z';

  @override
  String get architectComponentLockRatioHelp =>
      'Changing one dimension scales all three by the same factor.';

  @override
  String get architectComponentDimensionError =>
      'Enter a size from 0.1 to 10000 cm.';

  @override
  String get architectComponentDefaults => 'Default size';

  @override
  String get architectTemplateDesk => 'Desk';

  @override
  String get architectTemplateBasin => 'Basin';

  @override
  String get architectComponentToiletWall => 'Wall-hung toilet';

  @override
  String get architectComponentToiletFloor => 'Floor-standing toilet';

  @override
  String get architectComponentVanity => 'Washbasin cabinet';

  @override
  String get architectComponentBathtub => 'Bathtub';

  @override
  String get architectComponentShower => 'Shower';

  @override
  String get architectComponentBedDouble => 'Double bed';

  @override
  String get architectComponentBedSingle => 'Single bed';

  @override
  String get architectComponentWardrobe => 'Wardrobe';

  @override
  String get architectComponentDining => 'Table and chairs';

  @override
  String get architectComponentSofa => 'Sofa';

  @override
  String get architectComponentDesk => 'Desk';

  @override
  String get architectComponentKitchenBase => 'Base cabinet';

  @override
  String get architectComponentKitchenSink => 'Sink cabinet';

  @override
  String get architectComponentFridge => 'Refrigerator';

  @override
  String get architectComponentCooktop => 'Cooktop and oven';

  @override
  String get architectComponentExportJsonTooltip => 'Copy JSON';

  @override
  String get architectComponentExportJsonMsg => 'JSON copied to clipboard';

  @override
  String get architectComponentView2d => '2D view';

  @override
  String get architectComponentView3d => '3D view';

  @override
  String get architectApartment => 'Apartment';

  @override
  String architectApartmentScheduleNumber(String number) {
    return 'Apartment № $number';
  }

  @override
  String get architectRoom => 'Room';

  @override
  String get architectApartmentRooms => 'Rooms';

  @override
  String get architectUnassignedRooms => 'Unassigned rooms';

  @override
  String get architectApartmentAutoAssignment => 'Auto';

  @override
  String get architectApartmentNoRooms => 'No rooms within the outline.';

  @override
  String get architectApartmentBoundaryHelp =>
      'Snap prefers the outer face of exterior wall cores and the core axes of interior walls.';

  @override
  String get architectApartmentEditContour => 'Edit contour';

  @override
  String get architectApartmentGross => 'Contour area';

  @override
  String get architectApartmentNet => 'Room area';

  @override
  String get architectApartmentRoomsHelp =>
      'Rooms are assigned automatically by the largest overlapping area with an apartment. Each room is counted in full only once. Equal areas retain the current apartment. Rooms outside all apartments stay unassigned.';

  @override
  String get architectLineJoinSuccess => 'Lines joined';

  @override
  String get architectLineJoinIncompatible => 'Lines cannot be joined';

  @override
  String get architectLineJoinSelectSecond => 'Select second line to join';

  @override
  String get architectLineEditRejected => 'Line must be at least 1 mm long.';

  @override
  String get architectLineStyle => 'Line style';

  @override
  String get architectLineSolid => 'Continuous';

  @override
  String get architectLineDashed => 'Dashed';

  @override
  String get architectLineShortDashed => 'Short dashes';

  @override
  String get architectLineLongDashed => 'Long dashes';

  @override
  String get architectLineDotted => 'Dotted';

  @override
  String get architectLineSparseDotted => 'Sparse dots';

  @override
  String get architectLineDashDot => 'Dash–dot';

  @override
  String get architectLineDashDoubleDot => 'Dash–double dot';

  @override
  String get architectLineLongDashDot => 'Long dash–dot';

  @override
  String get architectLineLongShortDash => 'Long–short dash';

  @override
  String get architectLineDoubleDashDot => 'Double dash–dot';

  @override
  String get architectLinePatternEditor => 'Custom pattern';

  @override
  String get architectLineDeleteConfirmTitle => 'Delete line style';

  @override
  String architectLineDeleteConfirmPrompt(String name) {
    return 'Delete custom line style \"$name\"?';
  }

  @override
  String get architectLineStyleDeleted => 'Line style deleted.';

  @override
  String get architectLineDash => 'Dash';

  @override
  String get architectLineGap => 'Gap';

  @override
  String get architectLinePatternHint =>
      'Dashes, gaps and symbols. Sizes are measured on paper.';

  @override
  String get architectLinePatternRange => 'Enter 0.1–100 mm.';

  @override
  String get architectLinePatternAdd => 'Add pair';

  @override
  String get architectLinePatternRemove => 'Remove pair';

  @override
  String get architectLinePowerLine => 'Power line';

  @override
  String get architectLineSymbol => 'Symbol';

  @override
  String get architectLineSymbolNone => 'None';

  @override
  String get architectLineSymbolLightning => 'Lightning';

  @override
  String get architectLineSymbolCircle => 'Circle';

  @override
  String get architectLineSymbolSquare => 'Square';

  @override
  String get architectLineSymbolTriangle => 'Triangle';

  @override
  String get architectLineSymbolDiamond => 'Diamond';

  @override
  String get architectLineSymbolCross => 'Cross';

  @override
  String get architectLineSymbolArrow => 'Arrow';

  @override
  String get architectLineSymbolChevron => 'Chevron';

  @override
  String get architectLineSymbolCustom => 'Custom shape';

  @override
  String get architectLineSymbolSettings => 'Placement';

  @override
  String get architectLineSymbolDraw => 'Edit shape';

  @override
  String get architectLineSymbolSize => 'Size';

  @override
  String get architectLineSymbolSpacing => 'Repeat';

  @override
  String get architectLineSymbolFollow => 'Follow line direction';

  @override
  String get architectLineSymbolClearLine => 'Gap around symbol';

  @override
  String get architectLineSymbolDrawHint =>
      'Place points or draw freehand. You can add separate strokes.';

  @override
  String get architectLineSymbolPoints => 'Point by point';

  @override
  String get architectLineSymbolFreehand => 'Freehand';

  @override
  String get architectToolHatch => 'Hatch';

  @override
  String architectSelectionHatchesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hatches',
      one: '1 hatch',
    );
    return '$_temp0';
  }

  @override
  String get architectHatchPattern => 'Pattern';

  @override
  String get architectHatchCustom => 'Custom hatch';

  @override
  String get architectHatchHint =>
      'Layers of lines or symbols. Spacing and sizes are in mm on paper.';

  @override
  String get architectHatchDiagonal => 'Diagonal';

  @override
  String get architectHatchReverseDiagonal => 'Reverse diagonal';

  @override
  String get architectHatchHorizontal => 'Horizontal';

  @override
  String get architectHatchVertical => 'Vertical';

  @override
  String get architectHatchCross => 'Grid';

  @override
  String get architectHatchDiagonalCross => 'Crosshatch';

  @override
  String get architectHatchBrick => 'Brick';

  @override
  String get architectHatchConcrete => 'Concrete';

  @override
  String get architectHatchDots => 'Dots';

  @override
  String get architectHatchEarth => 'Earth';

  @override
  String get architectHatchScale => 'Scale';

  @override
  String get architectHatchBorder => 'Boundary';

  @override
  String architectHatchLayer(int number) {
    return 'Layer $number';
  }

  @override
  String get architectHatchAddLayer => 'Add layer';

  @override
  String get architectHatchSpacing => 'Spacing';

  @override
  String get architectHatchPhase => 'Offset';

  @override
  String get architectHatchShift => 'Row shift';

  @override
  String get architectHatchSymbolsOnly => 'Symbols only';

  @override
  String get architectHatchFinish => 'Finish';

  @override
  String get architectHatchDrawHint =>
      'Place at least three vertices and close the contour.';

  @override
  String get architectLineHatchBrickJoint => 'Joints';

  @override
  String get architectLineHatchAggregate => 'Aggregate';

  @override
  String get architectLineHatchGrain => 'Grain';

  @override
  String get architectLineHatchDots => 'Dots';

  @override
  String get architectLineHatchEarth => 'Earth';

  @override
  String get architectLineSymbolNewStroke => 'New stroke';

  @override
  String get architectLineSymbolCloseStroke => 'Close stroke';

  @override
  String architectLineSymbolRange(String minimum, String maximum, String unit) {
    return 'Enter $minimum–$maximum $unit.';
  }

  @override
  String get architectViewUnlimited => 'Unlimited';

  @override
  String get architectViewDepth => 'View depth';

  @override
  String get architectViewDepthInvalid =>
      'Enter a finite distance of at least 1 cm.';

  @override
  String get architectDrainageTitle => 'Drainage';

  @override
  String get architectDrainageGutter => 'Gutter';

  @override
  String get architectDrainagePipes => 'Downpipes';

  @override
  String get architectDrainagePipe => 'Downpipe';

  @override
  String get architectDrainageSmart => 'Smart downpipe';

  @override
  String get architectDrainageProfile => 'Profile';

  @override
  String get architectDrainageHalfRound => 'Half-round';

  @override
  String get architectDrainageBox => 'Box';

  @override
  String get architectDrainageMaterial => 'Material';

  @override
  String get architectDrainageSteel => 'Galvanized steel';

  @override
  String get architectDrainageAluminium => 'Aluminium';

  @override
  String get architectDrainagePvc => 'PVC';

  @override
  String get architectDrainageCopper => 'Copper';

  @override
  String get architectDrainageWidth => 'Width';

  @override
  String get architectDrainageDepth => 'Depth';

  @override
  String get architectDrainageAdd => 'Add downpipe';

  @override
  String get architectDrainagePlace => 'Place on plan';

  @override
  String get architectDrainagePrompt => 'Pick a position on the eaves.';

  @override
  String get architectDrainageOffset => 'From eaves start';

  @override
  String get architectDrainageDiameter => 'Diameter';

  @override
  String get architectDrainageClearance => 'Wall clearance';

  @override
  String get architectDrainageOutlet => 'Outlet elevation';

  @override
  String get architectDrainageBend => 'Bend angle';

  @override
  String get architectDrainageFacade => 'Facade';

  @override
  String get architectDrainageWall => 'Wall';

  @override
  String get architectDrainageAuto => 'Automatic';

  @override
  String get architectDrainageWaypoints => 'Waypoints';

  @override
  String get architectDrainageWaypointsHelp =>
      'Empty: automatic route. Manual: one point per line — inward offset; absolute elevation (m), top to bottom.';

  @override
  String get architectDrainageInvalid => 'Invalid value.';

  @override
  String get architectDrainageReady => 'Route is clear.';

  @override
  String get architectDrainageNoFacade => 'No facade found. Select a wall.';

  @override
  String get architectDrainageBlocked =>
      'Not enough room for the route. Adjust the position or waypoints.';

  @override
  String get architectDrainageOutside =>
      'Position is outside the exposed eaves.';

  @override
  String get architectDrainageNoRoof => 'Create a roof first.';

  @override
  String get architectRoofTimberTab => 'Framing';

  @override
  String get architectViewStep => 'Add jog';

  @override
  String get architectViewEditHint =>
      'Drag endpoints, jogs or the far boundary, then apply.';

  @override
  String get architectViewDepthBehindSteps =>
      'Place the far boundary beyond every segment.';

  @override
  String get architectViewStraight => 'Straighten';

  @override
  String get architectViewStepHint =>
      'Click beside the marker to set the jog station and offset. Repeat Add jog for more segments.';

  @override
  String get stairConstruction => 'Construction';

  @override
  String get stairSteel => 'Steel';

  @override
  String get stairTreadThickness => 'Tread thickness';

  @override
  String get stairStringerWidth => 'Stringer width';

  @override
  String get stairStringerDepth => 'Stringer depth';

  @override
  String get architectHatchWood => 'Wood';

  @override
  String get architectHatchMetal => 'Metal';

  @override
  String get architectHatchGenerator => 'Pattern generator';

  @override
  String get architectHatchGeneratorHint =>
      'Draw a motif with connected lines. Set its size and row spacing; the preview updates as you draw.';

  @override
  String get architectSketchOrtho => 'Orthogonal lines';

  @override
  String get architectSketchPreview => 'Repeat preview';

  @override
  String get architectTerrain => 'Terrain line';

  @override
  String get architectTerrainHint =>
      'Place points from left to right. Confirm to hide the building below this line in this elevation.';

  @override
  String get architectRoofPitchEdit => 'Roof pitch';

  @override
  String get architectRoofPitchHint =>
      'Drag the green point to change pitch and snap to a neighbouring roof. Tap the roof to choose a fixed axis. Pinch or use the mouse wheel to zoom.';

  @override
  String get architectRoofPitchAxis => 'Use eaves axis';

  @override
  String get architectStrokeWeight => 'Line weight';

  @override
  String get architectCutOpening => 'Cut opening';

  @override
  String get architectCutOpeningHint =>
      'Draw a closed contour inside the selected element, then confirm.';

  @override
  String get architectCutOpeningInvalid =>
      'Keep the opening inside the element, without touching its boundary or another opening.';

  @override
  String get architectHatchAutoHint => 'Fill: tap inside a closed contour.';

  @override
  String get architectHatchAutoFailed =>
      'No closed contour found. Close the boundary or draw it manually.';

  @override
  String get appSettingsTitle => 'Settings';

  @override
  String get uiSettingsCategory => 'UI';

  @override
  String get contextMenuTitle => 'Context menu';

  @override
  String get contextMenuLayout => 'Layout';

  @override
  String get contextMenuCircle => 'Fixed circle';

  @override
  String get contextMenuGrid => 'Fixed grid';

  @override
  String get contextMenuCombination => 'Combination';

  @override
  String get contextMenuDefault => 'Default';

  @override
  String get contextMenuSaveAs => 'New combination';

  @override
  String get contextMenuEdit => 'Edit';

  @override
  String get contextMenuName => 'Name';

  @override
  String get contextMenuEmpty => 'Empty';

  @override
  String get contextMenuMore => 'More';

  @override
  String get contextMenuAssignHint =>
      'Tap a slot to choose a command. Choosing a command already in use swaps the two slots. Other commands remain under More.';

  @override
  String contextMenuPage(int page, int total) {
    return 'More commands: page $page of $total. Tap for the next page.';
  }

  @override
  String get uiSettingsSaveFailed => 'Settings could not be saved. Try again.';

  @override
  String get architectViewVisibility => 'Visibility';

  @override
  String get architectSectionVisibility => 'Section visibility';

  @override
  String get architectSectionProjectRules => 'Project defaults';

  @override
  String get architectSectionViewRules => 'This section';

  @override
  String get architectSectionInherit => 'Use project';

  @override
  String get architectSectionCutAndView => 'Cut and view';

  @override
  String get architectSectionCutOnly => 'Cut only';

  @override
  String get architectSectionHidden => 'Hidden';

  @override
  String get architectSectionVisibilityHelp =>
      'Project defaults apply to all sections unless a section overrides them. Cut only shows the actual intersection with the section plane and omits the projection behind it. 3D and elevations keep their normal visibility.';

  @override
  String get bimGroup => 'Group';

  @override
  String get bimUngroup => 'Ungroup';

  @override
  String get bimEditGroup => 'Edit group';

  @override
  String get bimInsideGroup => 'Inside group';

  @override
  String get bimGroupDone => 'Done';

  @override
  String get bimGroupLabel => 'Group';

  @override
  String get bimOffsetDistance => 'Distance';

  @override
  String get bimOffsetCopy => 'Create copy (keep original)';

  @override
  String get bimOffsetByLine => 'Offset by line';

  @override
  String get bimOffsetSide => 'Pick a side';

  @override
  String get bimOffsetInvalid =>
      'Cannot offset. Check the selection, distance and side.';

  @override
  String get bimOffsetHelp =>
      'Enter a distance and pick a side. Copy creates parallel elements; uncheck it to change the selection. Connected segments meet at shared corners. Openings in closed contours stay in place. Copying a whole group creates a new group; copies made while editing a group stay in it. For branched chains or groups containing text and symbols, use Edit group to select applicable segments without branches. For walls, the distance is measured between core axes, independently of the drawing reference.';

  @override
  String get architectToolFloorDrain => 'Drain';

  @override
  String get architectDrainRound => 'Round';

  @override
  String get architectDrainLinear => 'Linear';

  @override
  String get architectDrainSlope => 'Fall';

  @override
  String get architectDrainDiameter => 'Diameter';

  @override
  String get architectDrainLength => 'Length';

  @override
  String get architectDrainWidth => 'Width';

  @override
  String get architectDrainFromRoom => 'Room';

  @override
  String get architectDrainOutline => 'Outline';

  @override
  String get architectDrainHint =>
      'Click the first point or the green tick to confirm the floor. Drag the grip to move the drain.';

  @override
  String get architectDrainOutsideFloor => 'Drain is outside the floor';

  @override
  String get architectDrainNearDoor => 'Drain is close to a door';

  @override
  String get architectDrainRoomNotFound => 'No closed room here';

  @override
  String get architectDrainInvalid => 'Drain cannot be placed here';

  @override
  String architectSelectionDrainsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count drains',
      one: '1 drain',
    );
    return '$_temp0';
  }

  @override
  String get architectComponentLinearDrain => 'Linear Floor Drain';

  @override
  String get architectComponentFloorDrain => 'Floor Drain';

  @override
  String get architectFloorDrainLibraryDesc =>
      'Draft wet room floor with falls and levels to drain';

  @override
  String get architectCategoryViews => 'Views';

  @override
  String get architectToolSection => 'Section';

  @override
  String get architectToolElevation => 'Elevation';

  @override
  String get architectOpenView => 'Open View';

  @override
  String get architectOpenSection => 'Open Section';

  @override
  String get architectOpenElevation => 'Open Elevation';

  @override
  String get architectViewRename => 'Rename';

  @override
  String get architectSectionHint => 'Two points → direction';

  @override
  String get architectElevationHint => 'Two points → direction';

  @override
  String get architectSelectModeRect => 'Box';

  @override
  String get architectSelectModePolygon => 'Polygon';

  @override
  String get architectSelectMarqueeHint =>
      'Click or drag opposite corners to select';

  @override
  String get architectSelectFinish => 'Select';

  @override
  String get architectFillSolid => 'Solid';

  @override
  String get architectDrawingColor => 'Color';

  @override
  String get architectColorGeneral => 'Basic';

  @override
  String get architectColorBgOup => 'Bulgaria · OUP';

  @override
  String get architectColorBgPup => 'Bulgaria · PUP';

  @override
  String get architectColorGermany => 'Germany · PlanZV';

  @override
  String get architectColorSearch => 'Code or name';

  @override
  String get architectColorCustom => 'Custom';

  @override
  String get architectColorOpacity => 'Opacity';

  @override
  String get architectColorInfo => 'About the palette';

  @override
  String get architectColorHexError => 'Enter six hexadecimal digits.';

  @override
  String get architectColorApprox =>
      'Screen colors are approximate. The RAL reference is stored separately; use a calibrated palette for precise print matching.';

  @override
  String get architectColorBgInfo =>
      'Ordinance No. 8, Annex 2: table 1 for OUP, table 2 for PUP. + and ++ mean lighter shades; − means darker. These are color palettes; complete planning symbols may also require borders, stripes and labels. PUP zone colors apply to PRZ/PZ drawings.';

  @override
  String get architectColorDeInfo =>
      'FNP/B-Plan color groups from PlanZV. The ordinance specifies named tones, not mandatory RGB or RAL codes. These are working approximations; complete planning symbols also include lines, hatching and labels.';

  @override
  String get architectColorBlack => 'Black';

  @override
  String get architectColorWhite => 'White';

  @override
  String get architectColorGray => 'Gray';

  @override
  String get architectColorRed => 'Red';

  @override
  String get architectColorBlue => 'Blue';

  @override
  String get architectColorGreen => 'Green';

  @override
  String get architectColorYellow => 'Yellow';

  @override
  String get architectColorOrange => 'Orange';

  @override
  String get architectColorResidential => 'Residential use';

  @override
  String get architectColorPublicServices => 'Public services';

  @override
  String get architectColorIndustrial => 'Industrial use';

  @override
  String get architectColorStorage => 'Storage';

  @override
  String get architectColorGreenSpace => 'Green space';

  @override
  String get architectColorArable => 'Arable land';

  @override
  String get architectColorPerennial => 'Permanent crops';

  @override
  String get architectColorUncultivated => 'Uncultivated land';

  @override
  String get architectColorForest => 'Forest';

  @override
  String get architectColorRecreationalForest => 'Recreational forest';

  @override
  String get architectColorWater => 'Water';

  @override
  String get architectColorTransport => 'Transport';

  @override
  String get architectColorUtilities => 'Utilities';

  @override
  String get architectColorHousingLowHigh => 'Housing zones · Zhm/Zhg';

  @override
  String get architectColorHousingMediumComplex => 'Housing zones · Zhs/Zhk';

  @override
  String get architectColorVillas => 'Villa zones · base';

  @override
  String get architectColorSpecialPurpose => 'Special purpose';

  @override
  String get architectColorCulturalLand => 'Cultural heritage land';

  @override
  String get architectColorPrimaryRoad => 'Primary roads';

  @override
  String get architectColorSecondaryRoad => 'Secondary roads';

  @override
  String get architectColorCollectingRoad => 'Collector roads';

  @override
  String get architectColorServingRoad => 'Local roads and parking';

  @override
  String get architectColorPedestrian => 'Sidewalks and pedestrian areas';

  @override
  String get architectColorHousingExisting => 'Housing · existing';

  @override
  String get architectColorHousingNew => 'Housing · proposed';

  @override
  String get architectColorPublicExisting => 'Public buildings · existing';

  @override
  String get architectColorPublicNew => 'Public buildings · proposed';

  @override
  String get architectColorHeritageBuilding => 'Heritage buildings';

  @override
  String get architectColorMixedUse => 'Mixed use';

  @override
  String get architectColorSpecialUse => 'Special building areas';

  @override
  String get architectColorRailway => 'Railway land';

  @override
  String get architectColorAgriculture => 'Agricultural land';

  @override
  String get architectRotationPivot => 'Pick centre';

  @override
  String get architectRotationReference => 'Pick point on element';

  @override
  String get architectRotationTarget => 'Pick angle';

  @override
  String get architectRotationPickPivot => 'Pick centre again';

  @override
  String get architectMirrorPickAnchor => 'Pick anchor again';

  @override
  String get architectViewChooseArrow => 'Choose an arrow';

  @override
  String get architectVisibleInSection => 'Visible in section';

  @override
  String architectViewDirectionSide(int side) {
    return 'Viewing direction $side';
  }

  @override
  String get wallPickerTitle => 'Walls';

  @override
  String get wallCategoryExterior => 'Exterior';

  @override
  String get wallCategoryInterior => 'Interior';

  @override
  String get wallCategoryParapet => 'Parapets';

  @override
  String get wallFavorites => 'Favorites';

  @override
  String get wallFavoriteToggle => 'Favorite type';

  @override
  String get wallPickerSearch => 'Type, material, thickness';

  @override
  String get wallPickerEmpty => 'No results';

  @override
  String wallVariantCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count variants',
      one: '1 variant',
    );
    return '$_temp0';
  }

  @override
  String get wallVariant => 'Variant';

  @override
  String get wallNewVariant => 'New variant';

  @override
  String get wallTypesShort => 'Types';

  @override
  String get wallNoInsulation => 'Uninsulated';

  @override
  String get wallParapetCap => 'Coping cap';

  @override
  String get wallParapetHandrail => 'Handrail';

  @override
  String wallMaterialThickness(String material, String thickness) {
    return '$material $thickness';
  }

  @override
  String get wallNewTypeScope => 'New type · existing walls are preserved';

  @override
  String get wallOptionalName => 'Optional';

  @override
  String get wallSaveToCatalog => 'Save as type';

  @override
  String get wallLayerDetails => 'Layer details';

  @override
  String get wallTypeDetails => 'Type details';

  @override
  String get wallLayerPosition => 'Position';

  @override
  String wallLayerBefore(String layer) {
    return 'Before $layer';
  }

  @override
  String get wallLayerAtEnd => 'At end';

  @override
  String get wallLayerMaterial => 'Material';

  @override
  String get wallLayerCoatings => 'Finishes';

  @override
  String get wallCopyFinish => 'Copy A → B';

  @override
  String get wallCopyFinishHelp => 'Copy finishes from A to unfinished side B';

  @override
  String get wallLayerCoreError =>
      'The core must be continuous and use base materials.';

  @override
  String get wallDrawingMode => 'Drawing mode';

  @override
  String get wallParapetDefaultHeight => 'Default height';

  @override
  String get wallCreate => 'Create';

  @override
  String get wallLayerLimit => 'Up to 20 layers are supported.';

  @override
  String get wallInvalidHeight => 'Enter a positive height.';

  @override
  String wallParapetGroup(String finish, String material) {
    return '$finish · $material';
  }

  @override
  String get roofUiShape => 'Shape';

  @override
  String get roofUiAssembly => 'Build-up';

  @override
  String get roofUiDetails => 'Details';

  @override
  String get roofUiSettings => 'Settings';

  @override
  String get roofUiMethod => 'Method';

  @override
  String get roofUiOnlyPlane => 'This plane';

  @override
  String roofUiWholeRoof(int count) {
    return 'Whole roof ($count)';
  }

  @override
  String get roofUiNewScope => 'For new roofs';

  @override
  String get roofUiSaveDefaults => 'Use for future roofs';

  @override
  String get roofSaveLibrary => 'Save to library';

  @override
  String get roofDeleteLibrary => 'Delete from library';

  @override
  String get roofLibrarySaved => 'Roof build-up saved to library.';

  @override
  String get roofLibraryDeleted => 'Roof build-up deleted from library.';

  @override
  String roofDeleteConfirm(String name) {
    return 'Delete \"$name\" from personal library?';
  }

  @override
  String get roofCustomNamePrompt => 'Build-up name';

  @override
  String get roofUiScopeHelp =>
      'Only edited fields change. Pipe positions stay with their own plane.';

  @override
  String get roofUiIndependentHelp =>
      'Changing one pitch makes the plane independent.';

  @override
  String get roofUiPreview => 'Diagram';

  @override
  String get roofUiPreviewHelp =>
      'Section follows the current settings. Tap to zoom.';

  @override
  String get roofUiNumericInvalid => 'Enter a valid value.';

  @override
  String get roofUiLayerPosition => 'Position';

  @override
  String roofUiBeforeLayer(String layer) {
    return 'Before $layer';
  }

  @override
  String get roofUiLayerEnd => 'At end';

  @override
  String get roofUiAbove => 'Above rafters';

  @override
  String get roofUiBetween => 'Between rafters';

  @override
  String get roofUiBelow => 'Below rafters';

  @override
  String get roofUiLayerActions => 'Layer actions';

  @override
  String get roofUiLayerEdit => 'Layer';

  @override
  String get roofUiStructureZone => 'Structural zone';

  @override
  String get roofUiInsulationFit =>
      'Between-rafter insulation exceeds the rafter depth.';

  @override
  String get roofUiParallelZone =>
      'Use one entry for the shared rafter and between-rafter zone.';

  @override
  String get roofUiAutoBreak => 'Automatic break position';

  @override
  String roofUiPoints(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points',
      one: '1 point',
    );
    return '$_temp0';
  }

  @override
  String get roofUiAutoPreview => 'New roof';

  @override
  String get roofUiAddRoof => 'Add';

  @override
  String roofUiReplaceRoof(int index, int count) {
    return 'Replace roof $index ($count)';
  }

  @override
  String get roofUiCreate => 'Create';

  @override
  String get roofUiReplace => 'Replace';

  @override
  String get roofUiTarget => 'Apply to';

  @override
  String roofUiGeneratedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count planes',
      one: '1 plane',
    );
    return '$_temp0';
  }

  @override
  String get roofUiReviewHelp => 'Other roofs are preserved.';

  @override
  String get roofUiUntouched => 'Keep current';

  @override
  String roofUiReplaceFloor(int count) {
    return 'All on storey ($count)';
  }

  @override
  String get roofUiNewLegend => 'New';

  @override
  String get roofUiKeptLegend => 'Preserved';

  @override
  String get architectHatchTransformHelp =>
      'Drag to rotate the hatch and change its scale. Scale snaps in 10% steps; direction snaps every 45°.';

  @override
  String get wallSystem => 'System';

  @override
  String get wallSystemLayered => 'Layers';

  @override
  String get wallSystemLogs => 'Round logs';

  @override
  String get wallSystemFrame => 'Stud partition';

  @override
  String get wallSystemPanels => 'Sandwich panels';

  @override
  String get wallMaterialSteel => 'Steel';

  @override
  String get wallMaterialPir => 'PIR';

  @override
  String get wallLogOverlap => 'Overlap (%)';

  @override
  String get wallLogTail => 'End extension (× diameter)';

  @override
  String get wallLogPitch => 'Course height';

  @override
  String get wallStudSpacing => 'Profile spacing';

  @override
  String get wallStudWidth => 'Profile width';

  @override
  String get wallMetalThickness => 'Metal thickness';

  @override
  String get wallCavityInsulation => 'Cavity insulation';

  @override
  String get wallSupportDepth => 'Support depth';

  @override
  String get wallPanelModule => 'Panel width';

  @override
  String get wallPanelMount => 'Mounting';

  @override
  String get wallPanelInFront => 'In front of columns';

  @override
  String get wallPanelBetween => 'Between columns';

  @override
  String get wallPanelsHorizontal => 'Horizontal panels';

  @override
  String get wallSystemInvalid => 'Check the construction dimensions.';

  @override
  String get wallSystemStraightOnly => 'This system uses straight walls.';

  @override
  String get wallLogHelp =>
      'Plans show the nominal diameter. Sections and 3D retain round logs, overlap and alternating corner courses.';

  @override
  String get wallFrameHelp =>
      'Boards, profiles and cavity insulation have independent dimensions.';

  @override
  String get wallPanelHelp =>
      'Panel and support depth are separate. Supports attach to the selected column faces.';

  @override
  String get wallColumnSupports => 'Column supports';

  @override
  String get wallMountingOffset => 'Mounting offset';

  @override
  String get wallMissingSupports =>
      'A support column is missing. Select its replacement.';

  @override
  String get wallLogCasing => 'Opening casing';

  @override
  String get wallLogCasingWidth => 'Casing width';

  @override
  String get wallLogSettlement => 'Settlement allowance';

  @override
  String get architectRoofPresetLogTimber => 'Timber · logs';

  @override
  String get wallLogDiameter => 'Diameter';

  @override
  String get wallRemoveMissingSupports => 'Remove missing';

  @override
  String get roofPanelPitched => 'Panels · pitched';

  @override
  String get roofPanelMembrane => 'Panels · membrane';

  @override
  String get roofPanelThickness => 'Panel';

  @override
  String get roofPanelSkin => 'Skin';

  @override
  String get roofPanelModule => 'Module';

  @override
  String get roofPanelRib => 'Rib height';

  @override
  String get roofPanelMinSlope => 'Min. pitch';

  @override
  String get roofPanelFrame => 'Steel frame';

  @override
  String get roofPanelBeamDepth => 'Beam depth';

  @override
  String get roofPanelBeamWidth => 'Beam width';

  @override
  String get roofPanelWeb => 'Web';

  @override
  String get roofPanelFlange => 'Flange';

  @override
  String get roofPanelFramesSpacing => 'Frame spacing';

  @override
  String get roofPanelPurlinDepth => 'Purlin depth';

  @override
  String get roofPanelPurlinWidth => 'Purlin flange';

  @override
  String get roofPanelPurlinMetal => 'Purlin gauge';

  @override
  String get roofPanelPurlinSpacing => 'Purlin spacing';

  @override
  String get roofPanelCutback => 'Core cutback';

  @override
  String get roofPanelUpstand => 'Upstand';

  @override
  String get roofPanelInvalid => 'Check the panel and frame dimensions.';

  @override
  String get roofPanelSlopeInvalid =>
      'Pitch is below the minimum for this system.';

  @override
  String get roofPanelHelp =>
      'Continuous panels on Z purlins and I beams. Set dimensions and minimum pitch for the selected system.';

  @override
  String get roofPanelColumns => 'Supporting columns';

  @override
  String get roofGutterPosition => 'Position';

  @override
  String get roofGutterExternal => 'External';

  @override
  String get roofGutterInternal => 'Internal';

  @override
  String get roofGutterInternalHelp =>
      'Open box channel at the roof edge. The pipe drops vertically; a structural collision requires another outlet or an opening.';

  @override
  String get architectOffsetOuterContour => 'Outer contour';

  @override
  String get architectOffsetInnerContour => 'Opening contour';

  @override
  String get architectOffsetContourHint =>
      'Offset every edge of the selected contour. Positive values expand it; negative values shrink it.';

  @override
  String get architectToolPan => 'Navigate';

  @override
  String get architectSelectionClear => 'Clear';

  @override
  String get architectSelectRectangleHint =>
      'Pick two opposite corners or drag a box. Use two fingers to pan.';

  @override
  String get architectSelectPolygonHint =>
      'Place vertices and close the polygon at its first point or with the check button.';

  @override
  String get architectCategoryEdit => 'Select';

  @override
  String get architectSelectReplace => 'Replace';

  @override
  String get architectSelectAdd => 'Add';

  @override
  String get architectSelectRemove => 'Remove';

  @override
  String get architectSelectCrossing => 'Crossing';

  @override
  String get architectSelectContained => 'Inside';

  @override
  String get architectSelectCrossingHelp =>
      'Select elements inside or crossing the selection boundary.';

  @override
  String get architectSelectContainedHelp =>
      'Select only elements entirely inside the selection boundary.';

  @override
  String architectSelectPreviewCount(int count) {
    return 'After selection: $count';
  }

  @override
  String wallLogSize(String size) {
    return 'Diameter $size';
  }

  @override
  String get wallChooseType => 'Choose type';

  @override
  String get wallSystemOptions => 'Construction details';

  @override
  String architectDrawSelectedType(String tool) {
    return 'Start drawing: $tool';
  }

  @override
  String get architectToolComponent => 'Object';

  @override
  String get architectProjectionLoading => 'Calculating view…';

  @override
  String get architectProjectionLoadFailed => 'Could not calculate the view.';

  @override
  String get wallMaterialAeratedConcrete => 'Aerated concrete';

  @override
  String get wallAutomatic => 'Auto';

  @override
  String get wallManual => 'Manual';

  @override
  String get wallExteriorSideLabel => 'Exterior side';

  @override
  String get wallLocationAutoHelp =>
      'Determines wall location from the closed contours of the storey.';

  @override
  String get wallSideAutoHelp =>
      'Points the exterior side outwards. Flipping manually preserves your chosen side.';

  @override
  String get wallTypeLocationHint =>
      'Initial value; automatic detection refines it from the contour.';

  @override
  String get wallExteriorUnresolved =>
      'Some walls need their location or exterior side specified.';

  @override
  String get wallExteriorReview => 'Review';

  @override
  String get architectPickTitle => 'Choose element';

  @override
  String get architectPickPrevious => 'Previous element';

  @override
  String get architectPickNext => 'Next element';

  @override
  String get architectPickAdd => 'Add to selection';

  @override
  String get architectPickRemove => 'Remove from selection';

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
      'Tap to select; use arrows for overlaps. Hold for actions.';

  @override
  String get architectSelectAll => 'By type';

  @override
  String get propertiesBasic => 'Basic';

  @override
  String get propertiesMore => 'More';

  @override
  String get propertiesExpand => 'Expand';

  @override
  String get propertiesCollapse => 'Collapse';

  @override
  String get propertiesUnsaved => 'Unsaved changes';

  @override
  String get propertiesUnsavedHelp =>
      'Save your changes or discard them before closing.';

  @override
  String get propertiesStay => 'Stay';

  @override
  String get propertiesDiscard => 'Discard';

  @override
  String get propertiesInvalid => 'Check the highlighted fields.';

  @override
  String get propertiesStale =>
      'The document changed. Reopen properties to edit the current version.';

  @override
  String get propertiesAutomaticValue => 'Automatic';

  @override
  String get propertiesCalculated => 'Calculated';

  @override
  String propertiesSelection(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get propertiesGeometry => 'Geometry';

  @override
  String get propertiesAppearance => 'Appearance';

  @override
  String get propertiesManual => 'Manual';

  @override
  String get propertiesClear => 'Clear value';

  @override
  String get propertiesDone => 'Done';

  @override
  String get propertiesSource => 'Source';

  @override
  String get propertiesScopeSelected => 'Selected elements';

  @override
  String get propertiesRadius => 'Radius';

  @override
  String get propertiesTextHeight => 'Text height';

  @override
  String get propertiesSaveOpen => 'Save and open';

  @override
  String get propertiesSlope => 'Slope';

  @override
  String get propertiesBaseOffset => 'Base offset';

  @override
  String get propertiesMixedCompositionHelp =>
      'Choose a type to replace the selected compositions.';

  @override
  String get propertiesDiameter => 'Diameter';

  @override
  String get commandIconAdd => 'Add';

  @override
  String get commandIconRemove => 'Remove';

  @override
  String get commandIconClose => 'Close';

  @override
  String get commandIconConfirm => 'Confirm';

  @override
  String get commandIconAddBox => 'Add to selection';

  @override
  String get commandIconAddCircle => 'Add item';

  @override
  String get commandIconRemoveCircle => 'Remove item';

  @override
  String get commandIconCheckBox => 'Selected';

  @override
  String get commandIconCheckBoxEmpty => 'Not selected';

  @override
  String get commandIconRemoveBox => 'Subtract from selection';

  @override
  String get commandIconCheckCircle => 'Complete';

  @override
  String get commandIconRadioOn => 'Active option';

  @override
  String get commandIconRadioOff => 'Inactive option';

  @override
  String get commandIconBack => 'Back';

  @override
  String get commandIconForward => 'Forward';

  @override
  String get commandIconUp => 'Move up';

  @override
  String get commandIconDown => 'Move down';

  @override
  String get commandIconChevronLeft => 'Previous';

  @override
  String get commandIconChevronRight => 'Next';

  @override
  String get commandIconExpandLess => 'Collapse';

  @override
  String get commandIconExpandMore => 'Expand';

  @override
  String get commandIconFirstPage => 'First page';

  @override
  String get commandIconLastPage => 'Last page';

  @override
  String get commandIconOutward => 'Open externally';

  @override
  String get commandIconDiagonalDown => 'Move diagonally';

  @override
  String get commandIconMoreHorizontal => 'More commands';

  @override
  String get commandIconMoreVertical => 'More options';

  @override
  String get commandIconSearch => 'Search';

  @override
  String get commandIconSearchOff => 'Clear search';

  @override
  String get commandIconZoomIn => 'Zoom in';

  @override
  String get commandIconZoomOut => 'Zoom out';

  @override
  String get commandIconRefresh => 'Refresh';

  @override
  String get commandIconSync => 'Synchronize';

  @override
  String get commandIconSyncProblem => 'Synchronization issue';

  @override
  String get commandIconUndo => 'Undo';

  @override
  String get commandIconRedo => 'Redo';

  @override
  String get commandIconHistory => 'History';

  @override
  String get commandIconSettings => 'Settings';

  @override
  String get commandIconProperties => 'Properties';

  @override
  String get commandIconInfo => 'Information';

  @override
  String get commandIconHelp => 'Help';

  @override
  String get commandIconWarning => 'Warning';

  @override
  String get commandIconError => 'Error';

  @override
  String get commandIconFilter => 'Filter';

  @override
  String get commandIconFilterOff => 'Clear filter';

  @override
  String get commandIconFilterList => 'Filter list';

  @override
  String get commandIconSort => 'Sort';

  @override
  String get commandIconDrag => 'Reorder';

  @override
  String get commandIconClearAll => 'Clear all';

  @override
  String get commandIconBackspace => 'Erase';

  @override
  String get commandIconSelect => 'Select';

  @override
  String get commandIconSelectAll => 'Select all';

  @override
  String get commandIconDeselect => 'Clear selection';

  @override
  String get commandIconMultiSelect => 'Multiple selection';

  @override
  String get commandIconPan => 'Pan';

  @override
  String get commandIconMove => 'Move';

  @override
  String get commandIconMoveTransverse => 'Move perpendicular';

  @override
  String get commandIconDuplicate => 'Duplicate';

  @override
  String get commandIconEdit => 'Edit';

  @override
  String get commandIconRename => 'Rename';

  @override
  String get commandIconDelete => 'Delete';

  @override
  String get commandIconDeleteAll => 'Delete all';

  @override
  String get commandIconRotate => 'Rotate';

  @override
  String get commandIconRotateLeft => 'Rotate left';

  @override
  String get commandIconMirrorMove => 'Mirror and move';

  @override
  String get commandIconMirrorCopy => 'Mirror and copy';

  @override
  String get commandIconFlipHorizontal => 'Flip horizontally';

  @override
  String get commandIconFlipVertical => 'Flip vertically';

  @override
  String get commandIconSwapHorizontal => 'Swap horizontally';

  @override
  String get commandIconSwapVertical => 'Swap vertically';

  @override
  String get commandIconSplit => 'Split element';

  @override
  String get commandIconCut => 'Cut';

  @override
  String get commandIconCutOpening => 'Cut opening';

  @override
  String get commandIconOffset => 'Offset';

  @override
  String get commandIconNewPoint => 'New point';

  @override
  String get commandIconJoin => 'Join elements';

  @override
  String get commandIconStraighten => 'Straighten';

  @override
  String get commandIconGroup => 'Group';

  @override
  String get commandIconUngroup => 'Ungroup';

  @override
  String get commandIconEditGroup => 'Edit group';

  @override
  String get commandIconFile => 'File';

  @override
  String get commandIconOpenFile => 'Open file';

  @override
  String get commandIconFolder => 'Folder';

  @override
  String get commandIconOpenFolder => 'Open folder';

  @override
  String get commandIconNewFolder => 'New folder';

  @override
  String get commandIconCopyFolder => 'Copy folder';

  @override
  String get commandIconFolderOff => 'Unavailable folder';

  @override
  String get commandIconFolderFavorite => 'Favorite folder';

  @override
  String get commandIconArchive => 'Archive';

  @override
  String get commandIconSave => 'Save';

  @override
  String get commandIconSaveAs => 'Save as';

  @override
  String get commandIconDownload => 'Download';

  @override
  String get commandIconUpload => 'Upload';

  @override
  String get commandIconPrint => 'Print';

  @override
  String get commandIconShare => 'Share';

  @override
  String get commandIconLink => 'Link';

  @override
  String get commandIconUnlink => 'Unlink';

  @override
  String get commandIconExternal => 'Open in new window';

  @override
  String get commandIconThemeDark => 'Dark theme';

  @override
  String get commandIconThemeLight => 'Light theme';

  @override
  String get commandIconThemeAuto => 'Automatic theme';

  @override
  String get commandIconLanguage => 'Language';

  @override
  String get commandIconUpdate => 'Check for updates';

  @override
  String get commandIconBug => 'Diagnostics';

  @override
  String get commandIconHome => 'Home';

  @override
  String get commandIconFavorite => 'Favorite';

  @override
  String get commandIconStar => 'Starred';

  @override
  String get commandIconBookmark => 'Bookmark';

  @override
  String get commandIconBookmarkAdd => 'Add bookmark';

  @override
  String get commandIconBookmarks => 'Bookmarks';

  @override
  String get commandIconEmail => 'Email';

  @override
  String get commandIconWifi => 'Local network';

  @override
  String get commandIconWifiOff => 'Network unavailable';

  @override
  String get commandIconComputer => 'Computer';

  @override
  String get commandIconStorage => 'Storage';

  @override
  String get commandIconPayment => 'Payment';

  @override
  String get commandIconSecurity => 'Security';

  @override
  String get commandIconVerified => 'Verified';

  @override
  String get commandIconLock => 'Lock';

  @override
  String get commandIconUnlock => 'Unlock';

  @override
  String get commandIconWall => 'Wall';

  @override
  String get commandIconDoor => 'Door';

  @override
  String get commandIconWindow => 'Window';

  @override
  String get commandIconColumn => 'Column';

  @override
  String get commandIconBeam => 'Beam';

  @override
  String get commandIconSlab => 'Slab';

  @override
  String get commandIconOpening => 'Opening';

  @override
  String get commandIconRoof => 'Roof';

  @override
  String get commandIconStairs => 'Stair';

  @override
  String get commandIconAxis => 'Grid axis';

  @override
  String get commandIconSection => 'Section';

  @override
  String get commandIconElevation => 'Elevation';

  @override
  String get commandIconBuilding => 'Building';

  @override
  String get commandIconNewBuilding => 'New building';

  @override
  String get commandIconBuildingOff => 'Hide building';

  @override
  String get commandIconStoreys => 'Storeys';

  @override
  String get commandIconZone => 'Zone';

  @override
  String get commandIconSchedule => 'Schedule table';

  @override
  String get commandIconZoneSchedule => 'Zone schedule';

  @override
  String get commandIconDimension => 'Dimension';

  @override
  String get commandIconLevel => 'Level';

  @override
  String get commandIconMeasure => 'Measure distance';

  @override
  String get commandIconMeasureArea => 'Measure area';

  @override
  String get commandIconMeasureAngle => 'Measure angle';

  @override
  String get commandIconMeasureRadius => 'Measure radius';

  @override
  String get commandIconLine => 'Line';

  @override
  String get commandIconPolyline => 'Polyline';

  @override
  String get commandIconRectangle => 'Rectangle';

  @override
  String get commandIconHatch => 'Hatch';

  @override
  String get commandIconText => 'Text';

  @override
  String get commandIconTextSize => 'Text size';

  @override
  String get commandIconTextIncrease => 'Larger text';

  @override
  String get commandIconTextDecrease => 'Smaller text';

  @override
  String get commandIconAlignLeft => 'Align left';

  @override
  String get commandIconAlignCenter => 'Align center';

  @override
  String get commandIconAlignTop => 'Align top';

  @override
  String get commandIconAlignBottom => 'Align bottom';

  @override
  String get commandIconLayers => 'Layers';

  @override
  String get commandIconGhostStoreys => 'Ghost storeys';

  @override
  String get commandIconSheets => 'Sheets';

  @override
  String get commandIconLayersOff => 'Hide layers';

  @override
  String get commandIconGrid => 'Grid';

  @override
  String get commandIconGridOff => 'Hide grid';

  @override
  String get commandIconTerrain => 'Terrain';

  @override
  String get commandIconFloorDrain => 'Floor drain';

  @override
  String get commandIconWater => 'Water';

  @override
  String get commandIconFoundation => 'Foundation';

  @override
  String get commandIconWallJoint => 'Wall junction';

  @override
  String get commandIconRoundedCorner => 'Round corner';

  @override
  String get commandIconLineStyle => 'Line style';

  @override
  String get commandIconLineWeight => 'Line weight';

  @override
  String get commandIconPoints => 'Points';

  @override
  String get commandIconMagnet => 'Snap';

  @override
  String get commandIconGesture => 'Freehand';

  @override
  String get commandIconComponent => 'Component library';

  @override
  String get commandIconFurniture => 'Furniture';

  @override
  String get commandIconBed => 'Bedroom';

  @override
  String get commandIconBath => 'Bathroom';

  @override
  String get commandIconKitchen => 'Kitchen';

  @override
  String get commandIconBalcony => 'Balcony';

  @override
  String get commandIconFence => 'Fence';

  @override
  String get commandIconCabin => 'Timber building';

  @override
  String get commandIconTree => 'Landscape element';

  @override
  String get commandIconAnalysis => 'Analysis';

  @override
  String get commandIconSeismic => 'Seismic analysis';

  @override
  String get commandIconBolt => 'Load';

  @override
  String get commandIconEngineering => 'Engineering';

  @override
  String get commandIconGraph => 'Model relationships';

  @override
  String get commandIconChart => 'Chart';

  @override
  String get commandIconView3D => '3D view';

  @override
  String get commandIconOrbit => 'Orbit';

  @override
  String get commandIconFly => 'Fly through';

  @override
  String get commandIconViewTop => 'Top view';

  @override
  String get commandIconViewFront => 'Front view';

  @override
  String get commandIconViewRight => 'Right view';

  @override
  String get commandIconViewBottom => 'Bottom view';

  @override
  String get commandIconViewBack => 'Back view';

  @override
  String get commandIconVisible => 'Show';

  @override
  String get commandIconHidden => 'Hide';

  @override
  String get commandIconFitView => 'Fit view';

  @override
  String get commandIconFullscreen => 'Full screen';

  @override
  String get commandIconExitFullscreen => 'Exit full screen';

  @override
  String get commandIconAspectRatio => 'Aspect ratio';

  @override
  String get commandIconPortrait => 'Portrait orientation';

  @override
  String get commandIconScreenRotate => 'Rotate screen';

  @override
  String get commandIconScreenLock => 'Lock orientation';

  @override
  String get commandIconCompare => 'Compare';

  @override
  String get commandIconCrop => 'Crop';

  @override
  String get commandIconOpacity => 'Opacity';

  @override
  String get commandIconImage => 'Image';

  @override
  String get commandIconImageAdd => 'Add image';

  @override
  String get commandIconImageFilter => 'Image effects';

  @override
  String get commandIconImageBroken => 'Image unavailable';

  @override
  String get commandIconCamera => 'Camera';

  @override
  String get commandIconPalette => 'Colors';

  @override
  String get commandIconFill => 'Fill';

  @override
  String get commandIconBrush => 'Brush';

  @override
  String get commandIconPixelated => 'Pixel rendering';

  @override
  String get commandIconSmooth => 'Smooth rendering';

  @override
  String get commandIconBook => 'Reading';

  @override
  String get commandIconLibrary => 'Library';

  @override
  String get commandIconBookClosed => 'Book';

  @override
  String get commandIconNotes => 'Notes';

  @override
  String get commandIconComment => 'Comment';

  @override
  String get commandIconList => 'List';

  @override
  String get commandIconNumberedList => 'Numbered list';

  @override
  String get commandIconChecklist => 'Checklist';

  @override
  String get commandIconWrapText => 'Wrap text';

  @override
  String get commandIconLineSpacing => 'Line spacing';

  @override
  String get commandIconTable => 'Table';

  @override
  String get commandIconPdf => 'PDF document';

  @override
  String get commandIconCode => 'Code';

  @override
  String get commandIconCodeOff => 'Hide code';

  @override
  String get commandIconFunctions => 'Formula';

  @override
  String get commandIconWatermark => 'Watermark';

  @override
  String get commandIconLayoutGrid => 'Grid layout';

  @override
  String get commandIconLayoutRows => 'Row layout';

  @override
  String get commandIconLayoutSidebar => 'Side panel';

  @override
  String get commandIconLayoutCarousel => 'Carousel view';

  @override
  String get commandIconLayoutCustom => 'Customize layout';

  @override
  String get commandIconPlay => 'Play';

  @override
  String get commandIconPlayCircle => 'Start playback';

  @override
  String get commandIconPause => 'Pause';

  @override
  String get commandIconPauseCircle => 'Pause playback';

  @override
  String get commandIconStop => 'Stop';

  @override
  String get commandIconStopCircle => 'Stop playback';

  @override
  String get commandIconNextTrack => 'Next track';

  @override
  String get commandIconPreviousTrack => 'Previous track';

  @override
  String get commandIconFastForward => 'Fast forward';

  @override
  String get commandIconFastRewind => 'Rewind';

  @override
  String get commandIconForwardTen => 'Forward ten seconds';

  @override
  String get commandIconReplayTen => 'Back ten seconds';

  @override
  String get commandIconRepeat => 'Repeat';

  @override
  String get commandIconRepeatOne => 'Repeat current';

  @override
  String get commandIconVolume => 'Sound';

  @override
  String get commandIconMute => 'Mute';

  @override
  String get commandIconVideo => 'Video';

  @override
  String get commandIconPresentation => 'Presentation';

  @override
  String get commandIconAnimation => 'Animation';

  @override
  String get commandIconMap => 'Map';

  @override
  String get commandIconLocation => 'Location';

  @override
  String get commandIconLocationAdd => 'Add location';

  @override
  String get commandIconLocationEdit => 'Edit location';

  @override
  String get commandIconLocate => 'Locate';

  @override
  String get commandIconCompass => 'Compass';

  @override
  String get commandIconGlobe => 'Coordinate system';

  @override
  String get commandIconRoute => 'Route';

  @override
  String get commandIconAlternativeRoute => 'Alternative route';

  @override
  String get commandIconTurnLeft => 'Turn left';

  @override
  String get commandIconTurnRight => 'Turn right';

  @override
  String get commandIconFlag => 'Waypoint';

  @override
  String get commandIconFinish => 'Finish';

  @override
  String get commandIconWalk => 'Walk';

  @override
  String get commandIconBicycle => 'Bicycle';

  @override
  String get commandIconTag => 'Tag';

  @override
  String get commandIconPin => 'Pin';

  @override
  String get commandIconCalendar => 'Date';

  @override
  String get commandIconMedical => 'Medical tools';

  @override
  String get commandIconFingerprint => 'Signature';

  @override
  String get commandIconAuto => 'Automatic';

  @override
  String get commandIconScience => 'Experimental tools';

  @override
  String get commandIconRocket => 'Launch';

  @override
  String get commandIconInventory => 'Presets';

  @override
  String get commandIconBalance => 'Structural checks';

  @override
  String get commandIconWeb => 'Web page';

  @override
  String get commandIconSpace => 'Space';

  @override
  String get commandIconRoadEdit => 'Edit route';

  @override
  String get commandIconLightbulb => 'Tips';

  @override
  String get commandIconGalleryTitle => 'Command icons';

  @override
  String get commandIconGallerySearch => 'Search commands';

  @override
  String get commandIconGalleryLight => 'Light';

  @override
  String get commandIconGalleryDark => 'Dark';

  @override
  String get commandIconAlignRight => 'Align right';

  @override
  String get commandIconPolygon => 'Polygon';

  @override
  String get commandIconArc => 'Arc';

  @override
  String get commandIconRoofGable => 'Gable roof';

  @override
  String get commandIconRoofHip => 'Hip roof';

  @override
  String get commandIconRoofShed => 'Shed roof';

  @override
  String get commandIconRoofFlat => 'Flat roof';

  @override
  String get commandIconRoofMansard => 'Mansard roof';

  @override
  String get commandIconSelectionContained => 'Select contained';

  @override
  String get commandIconSelectionCrossing => 'Select crossing';

  @override
  String get commandIconShadingEdges => 'Shaded edges';

  @override
  String get commandIconShadingSmooth => 'Smooth shading';

  @override
  String get commandIconShadingFlat => 'Flat shading';

  @override
  String get commandIconShadingWire => 'Wireframe';

  @override
  String get commandIconShadingXray => 'X-ray';

  @override
  String get commandIconMask => 'Mask (Wipeout)';

  @override
  String get commandIconMultileader => 'Multileader';

  @override
  String get commandIconSpline => 'Spline';

  @override
  String get commandIconEllipse => 'Ellipse';

  @override
  String get commandIconRoofSlope => 'Roof slope';

  @override
  String get commandIconLineArrow => 'Arrow line';

  @override
  String get commandIconLineDot => 'Dot line';

  @override
  String get commandIconDecorative3D => '3D Decor';

  @override
  String get commandUiCopyThisError => 'Copy this error';

  @override
  String get commandUiErrorCopiedToClipboard => 'Error copied to clipboard';

  @override
  String get commandUiCopied => 'Copied!';

  @override
  String get commandUiCopyAllLogs => 'Copy All Logs';

  @override
  String get commandUiGoToHome => 'Go to Home';

  @override
  String get commandUiCopyReport => 'Copy Report';

  @override
  String get commandUiViewErrorLog => 'View Error Log';

  @override
  String get commandUiHideTechnicalDetails => 'Hide technical details';

  @override
  String get commandUiShowTechnicalDetails => 'Show technical details';

  @override
  String get commandUiSearchByCountryProjectionOrEpsgCode =>
      'Search by country, projection, or EPSG code...';

  @override
  String get commandUiSaveSelection => 'Save Selection';

  @override
  String get commandUiHex => 'HEX';

  @override
  String get commandUiJsonBimJson => 'JSON (.bim.json)';

  @override
  String get commandUiCanvasBackground => 'Canvas Background';

  @override
  String get commandUiFlipOrientation => 'Flip Orientation';

  @override
  String get commandUiFlipHorizontal => 'Flip Horizontal';

  @override
  String get commandUiFlipVertical => 'Flip Vertical';

  @override
  String get commandUiShareExport => 'Share & Export';

  @override
  String get commandUiShareOriginalCdr => 'Share Original .CDR';

  @override
  String get commandUiExportAsPngImage => 'Export as PNG Image';

  @override
  String get commandUiPrintExportPdf => 'Print / Export PDF';

  @override
  String get commandUiTryAgain => 'Try Again';

  @override
  String get commandUiSearch => 'Search...';

  @override
  String get commandUiViewAsPlainText => 'View as Plain Text';

  @override
  String get commandUiContinueAnyway => 'Continue anyway';

  @override
  String get commandUiCloseSearch => 'Close Search';

  @override
  String get commandUiDisableWordWrap => 'Disable Word Wrap';

  @override
  String get commandUiEnableWordWrap => 'Enable Word Wrap';

  @override
  String get commandUiCopyAll => 'Copy All';

  @override
  String get commandUiShowRaw => 'Show Raw';

  @override
  String get commandUiPrettyPrint => 'Pretty Print';

  @override
  String get commandUiShowSecrets => 'Show Secrets';

  @override
  String get commandUiHideSecrets => 'Hide Secrets';

  @override
  String get commandUiEnableSyntaxHighlighting => 'Enable Syntax Highlighting';

  @override
  String commandUiFontSizeValue(String value1) {
    return 'Font Size ($value1)';
  }

  @override
  String commandUiFontSizeValue2(String value1) {
    return 'Font Size: $value1';
  }

  @override
  String get commandUiReadingMode => 'Reading Mode';

  @override
  String commandUiValueTapToChange(String value1) {
    return '$value1 (Tap to change)';
  }

  @override
  String get commandUiRemoveBookmark => 'Remove Bookmark';

  @override
  String get commandUiAddBookmark => 'Add Bookmark';

  @override
  String get commandUiSavedBookmarks => 'Saved Bookmarks';

  @override
  String get commandUiComicInfo => 'Comic Info';

  @override
  String commandUiPageValueError(String value1) {
    return 'Page $value1 Error';
  }

  @override
  String get commandUiDecrease => 'Decrease';

  @override
  String get commandUiIncrease => 'Increase';

  @override
  String get commandUiRestartFromPage1UponReachingTheEnd =>
      'Restart from page 1 upon reaching the end';

  @override
  String
  get commandUiAutomaticallySuspendPageTurnsWhileInspectingPanelsZoomedIn =>
      'Automatically suspend page turns while inspecting panels zoomed in';

  @override
  String commandUiErrorLoadingPageValue(String value1) {
    return 'Error loading page $value1';
  }

  @override
  String get commandUiToggleRawText => 'Toggle Raw Text';

  @override
  String get commandUiDelimiter => 'Delimiter';

  @override
  String get commandUiComma => 'Comma (,)';

  @override
  String get commandUiSemicolon => 'Semicolon (;)';

  @override
  String get commandUiTabT => 'Tab (\\t)';

  @override
  String get commandUiPipe => 'Pipe (|)';

  @override
  String get commandUiSearchRows => 'Search rows...';

  @override
  String get commandUiEmptyCsv => 'Empty CSV';

  @override
  String get commandUiNoMatches => 'No matches';

  @override
  String get commandUiShowingFirst1000RowsForPerformance =>
      'Showing first 1000 rows for performance';

  @override
  String get commandUiToggleHudText => 'Toggle HUD text';

  @override
  String get commandUiShowMetadata => 'Show metadata';

  @override
  String get commandUiPanZoom => 'Pan & Zoom';

  @override
  String get commandUiWindowLevelDragDragOnScreen =>
      'Window / Level Drag (Drag on screen)';

  @override
  String get commandUiRulerMeasurementMm => 'Ruler Measurement (mm)';

  @override
  String commandUiClearValue(String value1) {
    return 'Clear ($value1)';
  }

  @override
  String get commandUiSelectSeries => 'Select Series';

  @override
  String get commandUiRulerMeasurement => 'Ruler Measurement';

  @override
  String get commandUiPauseCine => 'Pause Cine';

  @override
  String get commandUiPlayCine => 'Play Cine';

  @override
  String get commandUiReset => 'Reset';

  @override
  String get commandUiSearchInDocument => 'Search in Document';

  @override
  String get commandUiCopyDocumentText => 'Copy Document Text';

  @override
  String get commandUiDocumentProperties => 'Document Properties';

  @override
  String get commandUiSearchInDocument2 => 'Search in document...';

  @override
  String get commandUiMinimizeControls => 'Minimize Controls';

  @override
  String get commandUiExitFullscreenEsc => 'Exit Fullscreen (ESC)';

  @override
  String commandUiElevationValueValueElements(String value1, String value2) {
    return 'Elevation: $value1 • $value2 elements';
  }

  @override
  String get commandUiIsolateStorey => 'Isolate Storey';

  @override
  String commandUiValueItems(String value1) {
    return '$value1 items';
  }

  @override
  String get commandUiIsolateCategory => 'Isolate Category';

  @override
  String commandUiValueElements(String value1) {
    return '$value1 elements';
  }

  @override
  String get commandUiIsolateLayer => 'Isolate Layer';

  @override
  String get commandUiApplyClose => 'Apply & Close';

  @override
  String get commandUiFitToScreen => 'Fit to Screen';

  @override
  String get commandUiImport => 'Import';

  @override
  String get commandUiExitMeasureMarkup => 'Exit Measure & Markup';

  @override
  String get commandUiMeasureTools => 'Measure Tools';

  @override
  String get commandUiSaveMergedDxf => 'Save Merged DXF';

  @override
  String get commandUiSaveAnnotatedDxf => 'Save Annotated DXF';

  @override
  String get commandUiCanvasTheme => 'Canvas Theme';

  @override
  String get commandUiExportAsFastKcad => 'Export as Fast KCAD';

  @override
  String get commandUiHideCadGrid => 'Hide CAD Grid';

  @override
  String get commandUiShowCadGrid => 'Show CAD Grid';

  @override
  String get commandUiDrawingProperties => 'Drawing Properties';

  @override
  String get commandUiShareFile => 'Share File';

  @override
  String get commandUiPrintExport => 'Print / Export';

  @override
  String get commandUiEnterAnnotationTextOrSelectAPresetBelow =>
      'Enter annotation text or select a preset below...';

  @override
  String get commandUiDeleteNote => 'Delete Note';

  @override
  String get commandUiUpdateNote => 'Update Note';

  @override
  String get commandUiAddNote => 'Add Note';

  @override
  String commandUiSnapValue(String value1) {
    return 'Snap $value1';
  }

  @override
  String get commandUiClearMeasurement => 'Clear measurement';

  @override
  String get commandUiExitMeasurement => 'Exit measurement';

  @override
  String get commandUiTight => 'Tight';

  @override
  String get commandUiRelaxed => 'Relaxed';

  @override
  String get commandUiPages => 'Pages';

  @override
  String get commandUiScroll => 'Scroll';

  @override
  String get commandUiSearchBook => 'Search Book';

  @override
  String get commandUiPageFlipModeTapForContinuous =>
      'Page Flip Mode (Tap for Continuous)';

  @override
  String get commandUiContinuousScrollTapForPages =>
      'Continuous Scroll (Tap for Pages)';

  @override
  String get commandUiReadingSettings => 'Reading Settings';

  @override
  String get commandUiBookInfo => 'Book Info';

  @override
  String get commandUiSearchInBookText => 'Search in book text...';

  @override
  String get commandUiOpeningEBook => 'Opening E-Book...';

  @override
  String get commandUiNoContentFound => 'No content found';

  @override
  String get commandUiPrevChapter => 'Prev Chapter';

  @override
  String get commandUiNextChapter => 'Next Chapter';

  @override
  String commandUiChapterValue(String value1) {
    return 'Chapter $value1';
  }

  @override
  String get commandUiPrev => 'Prev';

  @override
  String get commandUiRotate90Clockwise => 'Rotate 90° Clockwise';

  @override
  String get commandUiFitToViewCenter => 'Fit to View (Center)';

  @override
  String get commandUiTypeHereToPreview => 'Type here to preview';

  @override
  String get commandUiFolderName => 'Folder Name';

  @override
  String get commandUiEnterFolderDisplayName => 'Enter folder display name';

  @override
  String get commandUiEnterAmountInMax20 => 'Enter amount in € (max 20€)';

  @override
  String get commandUiEG10 => 'e.g. 10';

  @override
  String get commandUiRevolut => 'Revolut';

  @override
  String get commandUiPaypal => 'PayPal';

  @override
  String get commandUiFilterByCategory => 'Filter by category';

  @override
  String get commandUiIncludeSubfoldersOn => 'Include subfolders: ON';

  @override
  String get commandUiIncludeSubfoldersOff => 'Include subfolders: OFF';

  @override
  String get commandUiRenameFolder => 'Rename Folder';

  @override
  String get commandUiRemoveFolderFromList => 'Remove Folder from list';

  @override
  String get commandUiSelectFolder => 'Select Folder';

  @override
  String get commandUiFileNoLongerExistsOnTheDevice =>
      'File no longer exists on the device.';

  @override
  String get commandUiLicenses => 'Licenses';

  @override
  String get commandUiLogs => 'Logs';

  @override
  String get commandUiCopyUrl => 'Copy URL';

  @override
  String get commandUiCloseServer => 'Close Server';

  @override
  String get commandUiStopSharing => 'Stop Sharing';

  @override
  String get commandUiAllOptions => 'All Options';

  @override
  String get commandUiPlotterProperties => 'Plotter Properties';

  @override
  String get commandUiBackgroundCheckerboard => 'Background: Checkerboard';

  @override
  String get commandUiBackgroundDark => 'Background: Dark';

  @override
  String get commandUiBackgroundLight => 'Background: Light';

  @override
  String get commandUiRenderingCrispPixelPerfect =>
      'Rendering: Crisp (Pixel-perfect)';

  @override
  String get commandUiRenderingSmooth => 'Rendering: Smooth';

  @override
  String get commandUiSingleImageView => 'Single Image View';

  @override
  String get commandUiAllResolutionsGrid => 'All Resolutions Grid';

  @override
  String commandUiShareSizeValueValuePng(String value1, String value2) {
    return 'Share size ($value1×$value2 PNG)';
  }

  @override
  String get commandUiShareOriginalIcoFile => 'Share original .ico file';

  @override
  String get commandUiPrintSaveAsPdf => 'Print / Save as PDF';

  @override
  String get commandUiFlipImage => 'Flip Image';

  @override
  String get commandUiMoreActions => 'More Actions';

  @override
  String get commandUiPrintSavePdf => 'Print / Save PDF';

  @override
  String get commandUiResetViewTransforms => 'Reset View & Transforms';

  @override
  String commandUiFailedToRenderImageValue(String value1) {
    return 'Failed to render image: $value1';
  }

  @override
  String get commandUiBackToProject => 'Back to Project';

  @override
  String get commandUiResetZoom11 => 'Reset Zoom (1:1)';

  @override
  String get commandUiFormattedView => 'Formatted View';

  @override
  String get commandUiRawMarkdownSource => 'Raw Markdown Source';

  @override
  String get commandUiCopyMarkdown => 'Copy Markdown';

  @override
  String get commandUiMarkdownProperties => 'Markdown Properties';

  @override
  String commandUiPcbLayersValueValue(String value1, String value2) {
    return 'PCB Layers ($value1/$value2)';
  }

  @override
  String get commandUi1MmMeasurementGrid => '1mm Measurement Grid';

  @override
  String get commandUiTogglePadNumbers => 'Toggle Pad Numbers';

  @override
  String get commandUiBoardArchiveProperties => 'Board / Archive Properties';

  @override
  String get commandUiPcbCanvasTheme => 'PCB Canvas Theme';

  @override
  String get commandUiViewArchiveFiles => 'View Archive Files';

  @override
  String get commandUiTop => 'TOP';

  @override
  String get commandUiBottom => 'BOTTOM';

  @override
  String get commandUiAll => 'ALL';

  @override
  String get commandUiFitBoardToViewCenter => 'Fit Board to View (Center)';

  @override
  String get commandUiInteractiveZoomViewer => 'Interactive Zoom Viewer';

  @override
  String get commandUiSearchDesignatorValuePackageEGR110K =>
      'Search designator, value, package (e.g. R1, 10k)...';

  @override
  String commandUiPackageValuevalue(String value1, String value2) {
    return 'Package: $value1$value2';
  }

  @override
  String get commandUiOpenIn3DCadViewer => 'Open in 3D CAD Viewer';

  @override
  String get commandUiOpenPdfSchematic => 'Open PDF Schematic';

  @override
  String get commandUiViewKicadSchematic => 'View KiCad Schematic';

  @override
  String get commandUiSearchFilesInArchive => 'Search files in archive...';

  @override
  String commandUiAllValue(String value1) {
    return 'All ($value1)';
  }

  @override
  String get commandUiCouldNotLoadImage => 'Could not load image';

  @override
  String get commandUiCloseEsc => 'Close (Esc)';

  @override
  String get commandUiResetZoom100 => 'Reset Zoom (100%)';

  @override
  String get commandUiPreviousImageLeftArrow => 'Previous Image (Left Arrow)';

  @override
  String get commandUiNextImageRightArrow => 'Next Image (Right Arrow)';

  @override
  String get commandUiZoomIn => 'Zoom In (+)';

  @override
  String get commandUiZoomOut => 'Zoom Out (-)';

  @override
  String get commandUiFitToView => 'Fit to View';

  @override
  String get commandUiExitReadingModeBackToOriginalPdf =>
      'Exit Reading Mode (Back to Original PDF)';

  @override
  String get commandUiReadingModeReflowEBook =>
      'Reading Mode (Reflow / E-Book)';

  @override
  String get commandUiToggleInvertColors => 'Toggle Invert Colors';

  @override
  String get commandUiPdfProperties => 'PDF Properties';

  @override
  String get commandUiSharePdf => 'Share PDF';

  @override
  String get commandUiPrintPdf => 'Print PDF';

  @override
  String get commandUiFitPageToScreen => 'Fit Page to Screen';

  @override
  String get commandUiEnterPfxPassword => 'Enter PFX password';

  @override
  String get commandUiOriginalPdf => 'Original PDF';

  @override
  String get commandUiDecreaseFontSize => 'Decrease font size';

  @override
  String get commandUiIncreaseFontSize => 'Increase font size';

  @override
  String get commandUiSwipePages => 'Swipe Pages';

  @override
  String get commandUiViewOriginalPdfPage => 'View Original PDF Page';

  @override
  String get commandUiGroupByCategory => 'Group by category';

  @override
  String get commandUiSearchFilesInProject => 'Search files in project...';

  @override
  String get commandUiByCategory => 'By category';

  @override
  String get commandUiMoveUp => 'Move up';

  @override
  String get commandUiMoveDown => 'Move down';

  @override
  String get commandUiExitPresentation => 'Exit Presentation';

  @override
  String get commandUiRouteDetails => 'Route Details';

  @override
  String get commandUiShareRoute => 'Share Route';

  @override
  String get commandUiMapOverlays => 'Map Overlays';

  @override
  String get commandUiFitRoute => 'Fit Route';

  @override
  String get commandUiCenterOnLocation => 'Center on Location';

  @override
  String get commandUiShowMyLocation => 'Show My Location';

  @override
  String get commandUiCalibrateCompass => 'Calibrate Compass';

  @override
  String get commandUiHikingTrailsMarkings => 'Hiking Trails & Markings';

  @override
  String get commandUiWaymarkedTrailsOfficialMountainRouteColorsCodesFromOsm =>
      'Waymarked Trails: official mountain route colors & codes from OSM';

  @override
  String get commandUiMtbCyclingRoutes => 'MTB & Cycling Routes';

  @override
  String get commandUiWaymarkedTrailsDedicatedMountainBikeAndCyclingNetwork =>
      'Waymarked Trails: dedicated mountain bike and cycling network';

  @override
  String get commandUiAutocadDxfSColSWallSBeamSSlabSAxis =>
      'AutoCAD DXF (S-COL, S-WALL, S-BEAM, S-SLAB, S-AXIS)';

  @override
  String commandUiValueEntities(String value1) {
    return '$value1 entities';
  }

  @override
  String get commandUiWhitePageOn => 'White Page: ON';

  @override
  String get commandUiWhitePageOffTransparent =>
      'White Page: OFF (Transparent)';

  @override
  String get commandUiFindInText => 'Find in Text';

  @override
  String get commandUiExitReadingModeCodeLogView =>
      'Exit Reading Mode (Code/Log View)';

  @override
  String get commandUiReadingModeReflowOverflowEBook =>
      'Reading Mode (Reflow / Overflow / E-Book)';

  @override
  String get commandUiSwitchToProportionalFont => 'Switch to Proportional Font';

  @override
  String get commandUiSwitchToMonospaceFont => 'Switch to Monospace Font';

  @override
  String get commandUiTextProperties => 'Text Properties';

  @override
  String get commandUiFindInText2 => 'Find in text...';

  @override
  String get commandUiPreviousMatch => 'Previous Match';

  @override
  String get commandUiNextMatch => 'Next Match';

  @override
  String get commandUiRawView => 'Raw View';

  @override
  String get commandUiGoBack => 'Go Back';

  @override
  String get commandUiLoopOn => 'Loop: ON';

  @override
  String get commandUiLoopOff => 'Loop: OFF';

  @override
  String get commandUiPlaybackSpeed => 'Playback Speed';

  @override
  String get commandUiUnlockOrientation => 'Unlock Orientation';

  @override
  String get commandUiLockLandscape => 'Lock Landscape';

  @override
  String get commandUiUnmute => 'Unmute';

  @override
  String commandUiWorkbookSheetsValue(String value1) {
    return 'Workbook Sheets ($value1)';
  }

  @override
  String commandUiSheetValue(String value1) {
    return 'Sheet $value1';
  }

  @override
  String get commandUiSearchInSheet => 'Search in Sheet';

  @override
  String get commandUiAllSheets => 'All Sheets';

  @override
  String get commandUiSpreadsheetProperties => 'Spreadsheet Properties';

  @override
  String get commandUiSearchInActiveSheet => 'Search in active sheet...';

  @override
  String get commandUiCopyCellText => 'Copy Cell Text';

  @override
  String get commandUiCellContentCopiedToClipboard =>
      'Cell content copied to clipboard';

  @override
  String commandUiAllSheetsValue(String value1) {
    return 'All Sheets ($value1)';
  }

  @override
  String get commandOptionLightStudio => 'Light Studio';

  @override
  String get commandOptionDarkStudio => 'Dark Studio';

  @override
  String get commandOptionPureWhite => 'Pure White';

  @override
  String get commandOptionPureBlack => 'Pure Black';

  @override
  String get commandOptionDarkCad => 'Dark CAD';

  @override
  String get commandOptionTransparencyGrid => 'Transparency Grid';

  @override
  String get commandOptionFr4Green => 'FR4 Green';

  @override
  String get commandOptionMatteBlack => 'Matte Black';

  @override
  String get commandOptionArduinoBlue => 'Arduino Blue';

  @override
  String get commandOptionSparkfunRed => 'SparkFun Red';

  @override
  String get commandOptionHighContrast => 'High Contrast';

  @override
  String get commandOptionPcbLayersGerber => 'PCB Layers (Gerber)';

  @override
  String get commandOptionCncDrillHoles => 'CNC Drill Holes';

  @override
  String get commandOption3DCadModels => '3D CAD Models';

  @override
  String get commandOptionSchematicsCircuits => 'Schematics & Circuits';

  @override
  String get commandOptionImages3DRenders => 'Images & 3D Renders';

  @override
  String get commandOptionBillOfMaterialsBom => 'Bill of Materials (BOM)';

  @override
  String get commandOptionAssemblyPlacementCpl => 'Assembly & Placement (CPL)';

  @override
  String get commandOptionDocumentationDrawings => 'Documentation & Drawings';

  @override
  String get commandOptionSourceCadProject => 'Source CAD Project';

  @override
  String get commandOptionReportsNotes => 'Reports & Notes';

  @override
  String get commandOptionOtherFiles => 'Other Files';

  @override
  String get commandOptionGerbers => 'Gerbers';

  @override
  String get commandOptionPhotosRenders => 'Photos & Renders';

  @override
  String get commandOptionBomParts => 'BOM & Parts';

  @override
  String get commandOptionSchematics => 'Schematics';

  @override
  String get commandOptionDocsReports => 'Docs & Reports';

  @override
  String get commandOptionAllFiles => 'All Files';

  @override
  String get commandOptionLeftToRightWestern => 'Left to Right (Western)';

  @override
  String get commandOptionRightToLeftManga => 'Right to Left (Manga)';

  @override
  String get commandOptionVerticalScrollWebtoon => 'Vertical Scroll (Webtoon)';

  @override
  String get commandOptionLtr => 'LTR';

  @override
  String get commandOptionManga => 'Manga';

  @override
  String get commandOptionWebtoon => 'Webtoon';

  @override
  String get commandOptionLightPaper => 'Light Paper';

  @override
  String get commandOptionWarmSepia => 'Warm Sepia';

  @override
  String get commandOptionDarkCharcoal => 'Dark Charcoal';

  @override
  String get commandOptionSerifBook => 'Serif (Book)';

  @override
  String get commandOptionSansSerifModern => 'Sans-Serif (Modern)';

  @override
  String get commandOptionMonospaceClean => 'Monospace (Clean)';

  @override
  String get commandOptionPagesSwipe => 'Pages (Swipe)';

  @override
  String get commandOptionMonospace => 'Monospace';

  @override
  String get commandOptionPaginatedSwipe => 'Paginated (Swipe)';

  @override
  String get commandUiCheck => 'Check';

  @override
  String get architectColumnClearance => 'Column clearance';

  @override
  String get architectLevelFormat => 'Level units';

  @override
  String get architectProjectLevelSettings => 'Project level defaults';

  @override
  String get architectProjectionLevelPoint => 'Pick level point';

  @override
  String get architectProjectionLevelLabel => 'Place level label';

  @override
  String get architectLevelSymbol => 'Symbol';

  @override
  String get architectLevelPlan => 'Plan';

  @override
  String get architectLevelElevationFilled => 'Filled triangle';

  @override
  String get architectLevelHalfFilled => 'Half-filled triangle';

  @override
  String get architectLevelVertical => 'Vertical line';

  @override
  String get architectLevelVerticalFilled => 'Vertical line, filled';

  @override
  String get architectLevelTarget => 'Target quadrants';

  @override
  String get architectLevelDiamond => 'Benchmark diamond';

  @override
  String get architectInheritProject => 'Use project setting';

  @override
  String get architectPrecision => 'Decimal places';

  @override
  String get architectTextPaperHeight => 'Text height (mm on paper)';

  @override
  String get architectTextAlignment => 'Alignment';

  @override
  String get architectTextLeft => 'Left';

  @override
  String get architectTextCenter => 'Centre';

  @override
  String get architectTextRight => 'Right';

  @override
  String get architectTextWeight => 'Weight';

  @override
  String get architectTextRegular => 'Regular';

  @override
  String get architectTextSemibold => 'Semibold';

  @override
  String get architectTextBold => 'Bold';

  @override
  String get architectTextItalic => 'Italic';

  @override
  String get architectTextUnderline => 'Underline';

  @override
  String get architectTextBorder => 'Border line';

  @override
  String get architectPolylineOpen => 'Open contour';

  @override
  String get architectPolylineEdge => 'Move segment';

  @override
  String get architectDrainInvalidSurface =>
      'The floor cannot drain continuously to this grate. Adjust the contour or drain position.';

  @override
  String get architectPolylineClosed => 'Closed contour';

  @override
  String get architectFenestrationLeafShort => 'Leaf';

  @override
  String get architectFenestrationDetailsShort => 'Details';

  @override
  String get architectFenestrationTemplates => 'Templates';

  @override
  String get architectFenestrationElevationShort => 'Elevation';

  @override
  String get architectFenestrationPlanShort => 'Plan';

  @override
  String get architectFenestrationTransom => 'Transom';

  @override
  String get architectFenestrationTransomHeight => 'Transom height';

  @override
  String get architectFenestrationDoorBodyHeight => 'Door height';

  @override
  String get architectFenestrationTotalHeight => 'Overall height';

  @override
  String get architectFenestrationName => 'Name';

  @override
  String get architectFenestrationNewWindow => 'New window';

  @override
  String get architectFenestrationNewDoor => 'New door';

  @override
  String get architectFenestrationDiscardTitle => 'Unsaved changes';

  @override
  String get architectFenestrationDiscardMessage =>
      'Your model changes have not been saved.';

  @override
  String get architectFenestrationDiscard => 'Discard';

  @override
  String get architectFenestrationKeepEditing => 'Keep editing';

  @override
  String get architectFenestrationSaveError =>
      'Could not save the model. Try again.';

  @override
  String get architectFenestrationRedo => 'Redo';

  @override
  String get architectFenestrationEdit => 'Edit model';

  @override
  String get architectFenestrationInvalidSize => 'Invalid size';

  @override
  String get architectFenestrationInfill => 'Infill';

  @override
  String get architectFenestrationProfileDepth => 'Frame depth';

  @override
  String get architectFenestrationProfileFace => 'Frame face width';

  @override
  String get architectFenestration3DShort => '3D';

  @override
  String get architectFenestrationGlazing => 'Glazing';

  @override
  String get architectFenestrationGlazingSingleShort => 'Single';

  @override
  String get architectFenestrationGlazingDoubleShort => 'Double';

  @override
  String get architectFenestrationGlazingTripleShort => 'Triple';

  @override
  String get architectToolSearch => 'Find a tool';

  @override
  String get architectToolNoResults => 'No tools found.';

  @override
  String get architectSheetFit => 'Fit sheet';

  @override
  String get architectSheetReady => 'Ready for PDF';

  @override
  String get architectSheetCheck => 'Check layout';

  @override
  String get architectSheetOutside =>
      'A drawing or its title extends beyond the sheet margins. Move it or reduce its frame.';

  @override
  String get architectSheetOverlap =>
      'Drawings overlap. Move their frames apart.';

  @override
  String get architectSheetTitleOverlap =>
      'A drawing overlaps the title block. Move it or edit its boundary.';

  @override
  String get architectSheetMissingTemplate =>
      'The title block template is missing. Select a template.';

  @override
  String get architectSheetExported => 'PDF saved.';

  @override
  String architectSheetScaleAdjusted(int scale) {
    return 'The view fits at 1:$scale.';
  }

  @override
  String get architectSheetCrop => 'Crop';

  @override
  String get architectSheetCropRectangle => 'Rectangle';

  @override
  String get architectSheetCropPolygon => 'Polygon';

  @override
  String get architectSheetCropAddPoint => 'Add point';

  @override
  String get architectSheetCropRemovePoint => 'Remove point';

  @override
  String get architectSheetCropInvalid =>
      'The boundary crosses itself or has no area.';

  @override
  String get architectSheetPlaceHint => 'Choose a position for the drawing.';

  @override
  String get architectSheetSnap => 'Snap';

  @override
  String get architectSheetSelectDrawing => 'Select drawing';

  @override
  String get architectSheetCropHint =>
      'Move the boundary to crop the drawing without changing its scale. Fit view restores the full source.';

  @override
  String get architectSheetScaleHint =>
      'Changing scale also resizes the boundary. For example, 1:50 to 1:100 halves its width and height.';

  @override
  String get architectSheetVisibilityHint =>
      'Visibility applies only to this placement.';

  @override
  String get architectSheetFitView => 'Fit view';

  @override
  String get architectSheetExportOrder =>
      'PDF page order follows your selection.';

  @override
  String get architectSheetNoSpace =>
      'The view cannot fit in the available space. Move or resize the drawings, or place it freely.';

  @override
  String get architectSheetPlaceShort => 'View';

  @override
  String get architectCategoryServices => 'Services';

  @override
  String get architectServiceBodies => 'Risers';

  @override
  String get architectOpeningCircular => 'Round';

  @override
  String get architectOpeningCircularHelp =>
      'Round penetration for drainage, water or pipes. Two points define its bounds; the shorter side sets the diameter.';

  @override
  String get architectServiceVentSingle => 'Single vent block';

  @override
  String get architectServiceVentDouble => 'Twin vent block';

  @override
  String get architectServiceVentTransition => 'Concrete transition';

  @override
  String get architectServiceCompactVent => 'Compact LS 1';

  @override
  String get architectServiceCompactTransition => 'LS 1 transition';

  @override
  String get architectServiceCombinedRiser => 'Combined plumbing riser';

  @override
  String get architectServiceSewer => 'Drain Ø110';

  @override
  String get architectServiceWater => 'Water Ø32';

  @override
  String get architectServiceDryRiser => 'Dry riser DN100';

  @override
  String get architectServiceSleeve => 'Sleeve Ø160';

  @override
  String get architectServiceChimney => 'Chimney Ø180';

  @override
  String get architectServiceVentHelp =>
      'Concrete ventilation blocks, 300×250×200 or 500×300×200 mm, stacked vertically with hollow channels. For ventilation.';

  @override
  String get architectServiceTransitionHelp =>
      'Transition comprising two 500×300×200 mm concrete blocks. A schematic opening in the web connects the branch to the main channel; check the manufacturer’s installation detail.';

  @override
  String get architectServiceCompactHelp =>
      'Envelope based on Schiedel LS 1: 355×220 mm, 330 mm course. Main channel 200×170 mm and branch 90×170 mm. Transition geometry is schematic.';

  @override
  String get architectServiceCombinedHelp =>
      'Coordination layout, 500×250 mm: Ø110 drain, Ø50 pipe and two insulated Ø32 water pipes with an inspection cover. Coordinate the enclosure size for the project.';

  @override
  String get architectServicePipeHelp =>
      'Hollow pipe or sleeve with a clear bore. Intersected slabs are cut automatically; dimensions are in centimetres.';

  @override
  String get architectServiceDryHelp =>
      'Vertical DN100 steel pipe, 114.3 mm outside diameter. Coordination element; fittings and fire service design are specified by the project.';

  @override
  String get architectServiceChimneyHelp =>
      'Envelope 360×360 mm with Ø180 flue based on Schiedel ABSOLUT. Hollow ceramic liner, insulation, casing and ventilated cap. Above-roof height and clearances are project parameters.';

  @override
  String get architectServiceCap => 'Cap';

  @override
  String get architectServiceCapNone => 'Open top';

  @override
  String get architectServiceCapFlat => 'Flat';

  @override
  String get architectServiceCapPitched => 'Pitched';

  @override
  String get architectServiceCapConical => 'Conical';

  @override
  String get architectServiceAutoHeight => 'Follow roof';

  @override
  String get architectServiceAutoHeightHelp =>
      'Height follows the highest intersected roof surface plus the chosen extension. This is a geometry setting; the required height is determined by the project.';

  @override
  String get architectServiceAboveRoof => 'Above roof';

  @override
  String get architectServiceFlueDiameter => 'Flue Ø';

  @override
  String get architectServiceRoofClearance => 'Roof clearance';

  @override
  String get architectServiceVent => 'Vent Ø110';

  @override
  String get architectServiceFireplace => 'Fireplace';

  @override
  String get architectServiceFireplaceHelp =>
      'Compact 550×600 mm fireplace with combustion chamber, door, grate and Ø180 flue. Upper levels show only the chimney; its roof opening and flashing follow the fireplace when moved. The coordination envelope follows compact fireplace modules.';

  @override
  String get architectServiceAllStoreys => 'All levels';

  @override
  String get architectServiceAllStoreysHelp =>
      'One continuous element from the lowest storey to the roof. Switch off to start at its placement level. Edit or delete it on the placement level to update every plan.';

  @override
  String get architectServiceVentOutletHelp =>
      'Open Ø110 roof vent with weather collar and flashing. Automatic height and the above-roof extension can be adjusted.';

  @override
  String architectNewPointDistanceTitle(int endpoint) {
    return 'From end $endpoint';
  }

  @override
  String architectNewPointDistanceHelp(int endpoint) {
    return 'Distance along the wall from end $endpoint. Tap to enter an exact value.';
  }

  @override
  String get architectNewPointDistanceInvalid =>
      'Place the point within the wall, away from ends and openings.';

  @override
  String get wallFamilyBrick => 'Brick';

  @override
  String get wallFamilyAerated => 'Aerated concrete';

  @override
  String get wallFamilyConcrete => 'Concrete';

  @override
  String get wallFamilyPlasterboard => 'Plasterboard';

  @override
  String get wallFamilyBrickEps => 'Brick + EPS';

  @override
  String get wallFamilyBrickWool => 'Brick + wool';

  @override
  String get wallFamilyAeratedWool => 'Aerated concrete + wool';

  @override
  String get wallFamilyConcreteWool => 'Concrete + wool';

  @override
  String get wallFamilySandwich => 'Sandwich panel';

  @override
  String get wallFamilyLogs => 'Round logs';

  @override
  String get compositionDetails => 'Details';

  @override
  String get compositionTab => 'Composition';

  @override
  String get compositionPreset => 'Type';

  @override
  String get compositionTotal => 'Total';

  @override
  String compositionScopeType(int count) {
    return 'Type ($count)';
  }

  @override
  String compositionScopeSelection(int count) {
    return 'Selected ($count)';
  }

  @override
  String get compositionScopeThis => 'Only this';

  @override
  String get compositionFavorites => 'Favorites';

  @override
  String get compositionNoMatches => 'No matches';

  @override
  String get railingModel => 'Model';

  @override
  String get railingLegacy => 'Current parapet';

  @override
  String get railingSolidCap => 'Solid';

  @override
  String get railingSolidStainless => 'Solid + stainless';

  @override
  String get railingGlassChannel => 'Glass · channel';

  @override
  String get railingGlassPosts => 'Glass · posts';

  @override
  String get railingVerticalBars => 'Vertical bars';

  @override
  String get railingVerticalSlats => 'Slats';

  @override
  String get railingHeight => 'Height';

  @override
  String get railingSolidHeight => 'Solid part';

  @override
  String get railingTotalHeightHelp => 'Total height, including the handrail.';

  @override
  String get railingMount => 'Mounting';

  @override
  String get railingMountTop => 'Top';

  @override
  String get railingMountSide => 'Fascia';

  @override
  String get railingHandrailDiameter => 'Handrail Ø';

  @override
  String get railingPostSize => 'Post';

  @override
  String get railingPostSpacing => 'Maximum bay';

  @override
  String get railingGlassThickness => 'Glass';

  @override
  String get railingPanelWidth => 'Maximum panel';

  @override
  String get railingPanelGap => 'Joint';

  @override
  String get railingBottomGap => 'Bottom gap';

  @override
  String get railingInfillSpacing => 'Spacing';

  @override
  String get railingInfillWidth => 'Width';

  @override
  String get railingInfillDepth => 'Depth';

  @override
  String get railingCopingThickness => 'Coping';

  @override
  String get railingChannelWidth => 'Channel width';

  @override
  String get railingChannelHeight => 'Channel height';

  @override
  String get railingInvalid => 'Check the railing dimensions.';

  @override
  String get railingHasOpenings =>
      'Move or remove the wall’s doors and windows first.';

  @override
  String get railingUnsupportedOpenings =>
      'This railing cannot host doors or windows.';

  @override
  String get roofParapet => 'Parapet';

  @override
  String get roofParapetEnable => 'Parapet (Attic Wall)';

  @override
  String get roofParapetAdd => 'Add Parapet';

  @override
  String get roofParapetRemove => 'Remove Parapet';

  @override
  String get roofParapetHeight => 'Parapet Height';

  @override
  String get roofParapetCore => 'Structural Core';

  @override
  String get roofParapetInsulation => 'Exterior Insulation';

  @override
  String get roofParapetInteriorFinish => 'Interior Finish';

  @override
  String get roofParapetCoping => 'Coping Cap';

  @override
  String get roofParapetCopingProjection => 'Coping Drip Overhang';

  @override
  String get roofDownpipeType => 'Discharge Route';

  @override
  String get roofDownpipeExternal => 'External on Facade';

  @override
  String get roofDownpipeInternal => 'Internal Vertical Shaft (VT)';

  @override
  String get architectCategoryDecorative => '3D Decor';

  @override
  String get architectToolDecorativeProfile => 'Profile';

  @override
  String get architectDecorativeFreeform => 'Freeform';

  @override
  String get architectDecorativeStrip => 'Flat strip';

  @override
  String get architectDecorativeHintStrip =>
      'Trace the centreline. Finish for an open strip, or pick the first point to close it.';

  @override
  String get architectDecorativeInvalidStrip =>
      'Check the guide and strip width.';

  @override
  String get architectToolDecorativeFrame => 'Frame';

  @override
  String get architectToolDecorativeArc => 'Arc / Circle';

  @override
  String get architectToolDecorativeVoid => 'Cutout';

  @override
  String get architectToolDecorativeLibrary => '3D Studio';

  @override
  String get architectDecorativeDepth => 'Thickness';

  @override
  String get architectDecorativeLength => 'Length';

  @override
  String get architectDecorativeWidth => 'Width';

  @override
  String get architectDecorativeHeight => 'Height';

  @override
  String get architectDecorativeFrameWidth => 'Frame';

  @override
  String get architectDecorativeSolid => 'Solid';

  @override
  String get architectDecorativeNormalOffset => 'Offset';

  @override
  String get architectDecorativeMaterial => 'Material';

  @override
  String get architectDecorativeShowOnPlan => 'Show on plan';

  @override
  String get architectDecorativeShowAllOnPlan => '3D decor on plan';

  @override
  String get architectDecorativeStudioTitle => '3D Decorative Detail Studio';

  @override
  String get architectDecorativeTabFront => 'Facade';

  @override
  String get architectDecorativeTabProfile => 'Section';

  @override
  String get architectDecorativeTab3D => '3D View';

  @override
  String get architectDecorativeAddHole => 'Cut opening';

  @override
  String get architectDecorativeClearHoles => 'Clear openings';

  @override
  String get architectDecorativeDeleteOpening => 'Delete opening';

  @override
  String get architectDecorativeOverwrite => 'Overwrite';

  @override
  String get architectDecorativeSaveNewProfile => 'Save as new profile';

  @override
  String get architectDecorativeSaveLibrary => 'Save to library';

  @override
  String get architectDecorativeSavedMsg =>
      '3D decorative element saved to library.';

  @override
  String get architectDecorativeTemplates => 'Presets';

  @override
  String get architectDecorativePresetCornice => 'Eaves cornice';

  @override
  String get architectDecorativePresetWindowFrame => 'Window frame';

  @override
  String get architectDecorativePresetWindowSill => 'Window sill';

  @override
  String get architectDecorativePresetBracket => 'Eaves bracket';

  @override
  String get architectDecorativePresetKeystone => 'Keystone';

  @override
  String get architectDecorativePresetPilaster => 'Pilaster';

  @override
  String get architectDecorativePresetPerforatedPanel => 'Perforated panel';

  @override
  String get architectDecorativeMaterialEps => 'EPS profile';

  @override
  String get architectDecorativeMaterialPlaster => 'Plaster';

  @override
  String get architectDecorativeMaterialStone => 'Stone';

  @override
  String get architectDecorativeMaterialTimber => 'Timber';

  @override
  String get architectDecorativeMaterialConcrete => 'Concrete';

  @override
  String get architectDecorativeMaterialMetal => 'Metal';

  @override
  String get architectDecorativeStretchLeft => 'Stretch left';

  @override
  String get architectDecorativeStretchRight => 'Stretch right';

  @override
  String get architectDecorativeEditStudio => '3D Editor';

  @override
  String get architectDecorativeHintProfile =>
      'Tap or click to place a point. Drag to aim with the offset grip. Select the first point or Finish to close.';

  @override
  String get architectDecorativeDeleteModel => 'Delete model';

  @override
  String architectDecorativeDeleteModelConfirm(String name) {
    return 'Delete “$name”?';
  }

  @override
  String get architectDecorativePlacePoint => 'Place point';

  @override
  String get architectDecorativeInvalidProfile =>
      'The profile needs a closed outline without crossing edges.';

  @override
  String get architectDecorativeHintFrame =>
      'Tap two corners to place frame or panel.';

  @override
  String get architectDecorativeHintArc =>
      'Tap center and radius (or 3 arc points).';

  @override
  String get architectDecorativeHintVoid =>
      'Tap two corners on a decorative element to cut an opening.';

  @override
  String get architectPropertyStartHeight => 'Start Height (H1)';

  @override
  String get architectPropertyEndHeight => 'End Height (H2)';

  @override
  String get architectPropertyTiltAngle => 'Tilt Angle';

  @override
  String get architectWallSlopedTop => 'Sloped top (Gable)';

  @override
  String get architectWallSlopedTopHelp =>
      'Different height at start and end for gables and ramp walls';

  @override
  String get architectWallClipToRoof => 'Clip to roof';

  @override
  String architectWallCalculatedSlope(String angle, String percent) {
    return 'Slope: $angle° ($percent%)';
  }

  @override
  String get architectChamfer => 'Chamfer';

  @override
  String get architectFillet => 'Fillet';

  @override
  String get architectChamferDistance => 'Chamfer distance';

  @override
  String get architectFilletRadius => 'Fillet radius';

  @override
  String get architectApplyToAllCorners => 'Apply to all corners';

  @override
  String get architectApplyToCorner => 'Apply to selected corner';

  @override
  String get architectChamferFilletInvalid =>
      'The exact value does not fit, or the exterior sides conflict.';

  @override
  String get architectLayers => 'Layers';

  @override
  String get architectNewLayer => 'New Layer';

  @override
  String get architectLayerName => 'Layer name';

  @override
  String get architectDeleteLayer => 'Delete layer';

  @override
  String get architectChangeLayer => 'Change layer';

  @override
  String architectCurrentLayer(String name) {
    return 'Current layer: $name';
  }

  @override
  String get architectSelectLayer => 'Select layer';

  @override
  String get architectCannotDeleteStandardLayer =>
      'Standard layers cannot be deleted';

  @override
  String get architectLayerColor => 'Layer color';

  @override
  String get architectAllLayersVisible => 'Show all layers';

  @override
  String get architectLayerWalls => 'Walls';

  @override
  String get architectLayerDoors => 'Doors';

  @override
  String get architectLayerWindows => 'Windows';

  @override
  String get architectLayerSlabs => 'Slabs';

  @override
  String get architectLayerRoofs => 'Roofs';

  @override
  String get architectLayerColumns => 'Columns';

  @override
  String get architectLayerBeams => 'Beams';

  @override
  String get architectLayerStairs => 'Stairs';

  @override
  String get architectLayerZones => 'Rooms & Zones';

  @override
  String get architectLayerDimensions => 'Dimensions';

  @override
  String get architectLayerText => 'Text & Annotations';

  @override
  String get architectLayerGrid => 'Grid Axes';

  @override
  String get architectLayerHatches => 'Hatches';

  @override
  String get architectLayerCad => 'CAD Lines';

  @override
  String get architectLayerDrainage => 'Site & Drainage';

  @override
  String get architectFindAndSelect => 'Find & Select';

  @override
  String get architectFindAndSelectHelp =>
      'Filter elements by criteria across storeys and batch modify properties';

  @override
  String get architectScopeAllStoreys => 'All storeys';

  @override
  String get architectScopeActiveStorey => 'Active storey';

  @override
  String get architectScopeSpecificStorey => 'Specific storey';

  @override
  String get architectSampleFromSelection => 'Pick from selected';

  @override
  String get architectSampleFromSelectionTooltip =>
      'Populate criteria matching the currently selected element';

  @override
  String get architectFilterCriteria => 'Criteria';

  @override
  String architectFilterMatchesCount(int count, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys storeys',
      one: '1 storey',
    );
    return '$count elements found ($_temp0)';
  }

  @override
  String architectFilterMatchesSimple(int count) {
    return '$count matching elements';
  }

  @override
  String get architectBatchModify => 'Batch Modify';

  @override
  String architectBatchModifyApply(int count) {
    return 'Apply changes to $count elements';
  }

  @override
  String get architectSkinOnly => 'Keep current dimensions (Skin only)';

  @override
  String get architectSkinOnlyDesc =>
      'Applies new raster/skin without altering opening width, height, or sill';

  @override
  String get architectTargetRasterStyle => 'New raster / style';

  @override
  String get architectCreateCustomRaster => 'Design custom raster...';

  @override
  String get architectChangeDimensions => 'Change dimensions';

  @override
  String get architectChangeSpecId => 'Change specification mark';

  @override
  String get architectNewWidth => 'New width';

  @override
  String get architectNewHeight => 'New height';

  @override
  String get architectNewSillHeight => 'New sill height';

  @override
  String get architectNewSpecId => 'New mark (spec ID)';

  @override
  String get architectSelectMatching => 'Select on current storey';

  @override
  String get architectSwitchStoreyAndSelect => 'Go to storey & select';

  @override
  String get architectOperatorExact => 'Equal (=)';

  @override
  String get architectOperatorGreater => 'Greater (>)';

  @override
  String get architectOperatorLess => 'Less (<)';

  @override
  String get architectOperatorAny => 'Any';

  @override
  String get architectFilterAnyStyle => 'Any raster / style';

  @override
  String architectBatchModifySuccess(int count, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys storeys',
      one: '1 storey',
    );
    return 'Successfully modified $count elements across $_temp0';
  }

  @override
  String get architectPreserveDimensionsTooltip =>
      'Keep existing dimensions when changing style';

  @override
  String get architectCopyElementsByStorey => 'Copy Elements by Storeys...';

  @override
  String get architectCopyToStoreys => 'Copy to Storeys...';

  @override
  String get architectCopyToStoreysTooltip =>
      'Copy selected elements to other building storeys';

  @override
  String get architectManageStoreys => 'Storey Manager...';

  @override
  String get architectStoreysScreenTitle => 'Building Storeys & Typical Floors';

  @override
  String get architectCopySourceStorey => 'Source Storey (Template)';

  @override
  String get architectCopyTargetStoreys => 'Target Storeys';

  @override
  String get architectCopyAllStoreyElements => 'Entire storey layout';

  @override
  String architectCopySelectedOnly(int count) {
    return 'Selected elements only ($count)';
  }

  @override
  String get architectCopyModeTitle => 'Transfer Mode';

  @override
  String get architectCopyModeReplace => 'Replace existing';

  @override
  String get architectCopyModeReplaceHelp =>
      'Clear existing elements of selected types on target storeys';

  @override
  String get architectCopyModeMerge => 'Append / Merge';

  @override
  String get architectCopyModeMergeHelp =>
      'Keep existing elements on target storeys and append new copies';

  @override
  String get architectAdjustWallHeightsToStorey =>
      'Adapt wall heights to target storey';

  @override
  String get architectAdjustElevationMarkers =>
      'Recalculate elevation markers to target level';

  @override
  String get architectPreserveGroups => 'Preserve element groups';

  @override
  String get architectSelectAllAbove => 'All above current';

  @override
  String get architectSelectAllStoreys => 'All storeys';

  @override
  String get architectClearStoreySelection => 'Clear';

  @override
  String get architectBatchAddStoreys => 'Generate Typical Storeys...';

  @override
  String get architectBatchAddCount => 'Number of storeys';

  @override
  String get architectBatchAddHeight => 'Storey height (m)';

  @override
  String get architectBatchAddPrefix => 'Name prefix';

  @override
  String get architectBatchAddButton => 'Generate Storeys';

  @override
  String get architectCopyElementsButton => 'Copy Elements';

  @override
  String architectCopySuccess(int count, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys storeys',
      one: '1 storey',
    );
    return 'Successfully copied $count elements across $_temp0';
  }

  @override
  String get architectNoTargetStoreysSelected =>
      'Please select at least one target storey';

  @override
  String get architectNoElementsSelected => 'No elements selected to copy';

  @override
  String get architectCategoryWalls => 'Walls, Doors & Windows';

  @override
  String get architectCategoryColumns => 'Columns';

  @override
  String get architectCategoryBeams => 'Beams';

  @override
  String get architectCategorySlabs => 'Slabs';

  @override
  String get architectCategoryZones => 'Zones & Rooms';

  @override
  String get architectCategoryStairsOpenings => 'Stairs & Voids';

  @override
  String get architectCategoryDimensions => 'Dimensions & Levels';

  @override
  String get architectCategoryDrafting2D => '2D CAD & Annotations';

  @override
  String get architectCategoryComponents => 'Components & Fixtures';

  @override
  String get architectCategoryRoofs => 'Roofs';

  @override
  String get architectStoreyElevationLabel => 'Elevation';

  @override
  String get architectStoreyHeightLabel => 'Height';

  @override
  String architectStoreyElementsCount(int count) {
    return '$count elements';
  }

  @override
  String get architectAddStoreyAbove => 'Add storey above';

  @override
  String architectDeleteStoreyConfirm(String name) {
    return 'Delete storey $name? All elements on it will be removed.';
  }

  @override
  String get architectTypicalFloorBadge => 'Typical Floor';

  @override
  String get architectPlanPreviewTitle => 'Floor Plan Preview';

  @override
  String get architectStoreyStackTab => 'Storey Stack';

  @override
  String get architectCopyStoreyTab => 'Copy Elements';

  @override
  String get architectCopyCategoriesTitle => 'Transfer Categories';

  @override
  String get architectNoDrawnElements => 'No elements drawn on this storey';

  @override
  String get commandIconCadUnderlay => 'CAD Underlay (DXF/DWG)';

  @override
  String get commandIconRasterUnderlay =>
      'Raster Underlay (2-Point Calibration)';

  @override
  String get architectToolCategoryUnderlays => 'Underlays';

  @override
  String get architectToolCadUnderlay => 'CAD Underlay';

  @override
  String get architectToolCadUnderlayTooltip =>
      'Add a DWG, DXF, PDF, KCAD, or image underlay';

  @override
  String get architectToolRasterUnderlay => 'Raster Underlay';

  @override
  String get architectToolRasterUnderlayTooltip =>
      'Insert scanned image or PDF with opacity and 2-point scale calibration';

  @override
  String get architectLayerCadUnderlay => 'CAD Underlay';

  @override
  String get architectLayerRasterUnderlay => 'Raster Underlay';

  @override
  String get architectLayerGeodesyContours => 'Geodesy & Contours';

  @override
  String get architectCadUnderlayImport => 'Load DWG/DXF';

  @override
  String get architectCadUnderlayReplace => 'Update / Replace';

  @override
  String get architectCadUnderlayReplaceTooltip =>
      'Replace or update with another DWG/DXF file while preserving coordinate alignment';

  @override
  String get architectCadUnderlayAutoReload => 'Auto-reload';

  @override
  String get architectCadUnderlayAutoReloadTooltip =>
      'Automatically reload underlay when the external file is modified';

  @override
  String get architectCadUnderlayOriginLocked => 'Origin Locked';

  @override
  String get architectCadUnderlayOriginLockedTooltip =>
      'Keep reference origin fixed when updating or replacing underlay so geometry never shifts';

  @override
  String get architectCadUnderlayReloadNow => 'Refresh';

  @override
  String get architectCadUnderlayLayersFilter => 'DXF Layers';

  @override
  String get architectCadUnderlayRemove => 'Remove Underlay';

  @override
  String architectCadUnderlayReloadedNotice(String fileName) {
    return 'CAD underlay refreshed: $fileName';
  }

  @override
  String architectCadUnderlayLoadedSuccess(String fileName) {
    return 'CAD underlay loaded ($fileName)';
  }

  @override
  String architectGeodesyBadge(int contours) {
    return 'G-TOPO: $contours contours';
  }

  @override
  String get architectGeodesyApplyToTerrain => 'To 3D Terrain';

  @override
  String architectGeodesyAppliedToTerrainNotice(int count) {
    return 'Transferred $count elevation points to 3D Terrain';
  }

  @override
  String get architectCadUnderlayEmptyHint =>
      'Load an external DWG/DXF as a read-only background underlay for this storey';

  @override
  String get architectRasterUnderlayImport => 'Insert Image / PDF';

  @override
  String get architectRasterUnderlayEmptyHint =>
      'Insert a scanned survey, sketch, JPG/PNG or PDF and calibrate by 2 points';

  @override
  String get architectRasterCalibrate2Pt => '2-Point Calibrate';

  @override
  String get architectRasterCalibrateStep1 =>
      'Click Point 1 on the raster underlay';

  @override
  String get architectRasterCalibrateStep2 =>
      'Click Point 2 on the raster underlay';

  @override
  String get architectRasterCalibrateCancel => 'Cancel calibration';

  @override
  String get architectRasterCalibrateDialogTitle =>
      '2-Point Scale & Alignment Calibration';

  @override
  String get architectRasterCalibrateRealDistanceLabel =>
      'Real distance between Point 1 and Point 2 (m)';

  @override
  String architectRasterCalibrateCurrentDistance(String distance) {
    return 'Current uncalibrated length: $distance m';
  }

  @override
  String get architectRasterAlignModeLabel =>
      'Orientation / Deskew (Point 1 → Point 2)';

  @override
  String get architectRasterAlignKeepAngle => 'Keep current angle (scale only)';

  @override
  String get architectRasterAlignHorizontal => 'Align horizontally (0°)';

  @override
  String get architectRasterAlignVertical => 'Align vertically (90°)';

  @override
  String get architectRasterCalibrateApply => 'Calibrate';

  @override
  String architectRasterCalibratedSuccess(String mmPerPixel) {
    return 'Raster underlay calibrated ($mmPerPixel mm/px)';
  }

  @override
  String get architectRasterOpacityLabel => 'Opacity';

  @override
  String get architectRasterLockPosition => 'Lock';

  @override
  String get architectRasterUnlockPosition => 'Unlock';

  @override
  String get architectRasterResetTransform => 'Reset';

  @override
  String get architectRasterSelectPdfPageTitle =>
      'Select PDF Page for Underlay';

  @override
  String architectRasterPdfPageLabel(int page, int total) {
    return 'Page $page of $total';
  }

  @override
  String get architectRasterImportPdfButton => 'Import Page';

  @override
  String get architectUnderlayContextMenu => 'Underlay Options';

  @override
  String get architectUnderlayEdit => 'Edit Properties';

  @override
  String get architectUnderlayScale => 'Scale';

  @override
  String get architectUnderlayMask => 'Mask / Crop';

  @override
  String get architectUnderlayMaskRect => 'Rectangular Mask';

  @override
  String get architectUnderlayMaskPolygon => 'Polygonal Mask';

  @override
  String get architectUnderlayMaskClear => 'Clear Mask';

  @override
  String get architectUnderlayMaskToggle => 'Toggle Mask';

  @override
  String get architectUnderlayMaskRectPrompt =>
      'Drag across the underlay to define the rectangular crop area';

  @override
  String get architectUnderlayMaskPolyPrompt =>
      'Click points to define crop boundary polygon. Tap Finish to close.';

  @override
  String get architectUnderlayMaskFinish => 'Finish Mask';

  @override
  String get architectUnderlayMaskCancel => 'Cancel Mask';

  @override
  String get architectUnderlayCadScaleTitle => 'CAD Underlay Scale & Units';

  @override
  String get architectUnderlayCadScaleUnitsLabel => 'Drawing units per meter';

  @override
  String get architectUnderlayCadScaleMeters => 'Meters (1 unit = 1 m)';

  @override
  String get architectUnderlayCadScaleMm => 'Millimeters (1000 units = 1 m)';

  @override
  String get architectUnderlayCadScaleCm => 'Centimeters (100 units = 1 m)';

  @override
  String get architectUnderlayCadScaleInches => 'Inches (39.37 units = 1 m)';

  @override
  String get architectUnderlayCadScaleCustom => 'Custom Scale Ratio';

  @override
  String get architectUnderlayCadScale2Pt => '2-Point CAD Calibrate';

  @override
  String get architectUnderlayEditDialogTitle => 'Underlay Settings';

  @override
  String architectUnderlayLoadError(String error) {
    return 'Could not load underlay: $error';
  }

  @override
  String get architectUnderlayReposition => 'Reposition';

  @override
  String get architectUnderlayRepositionTooltip =>
      'Reposition CAD underlay by picking a new control point';

  @override
  String get architectUnderlayPickPointTitle => 'Select CAD Control Point';

  @override
  String get architectUnderlayPickPointInstruction =>
      'Pan, zoom, and select an axis intersection, corner, or reference point';

  @override
  String get architectUnderlayPickPointConfirm => 'Confirm Control Point';

  @override
  String get architectUnderlaySnapIntersection => 'Intersection';

  @override
  String get architectUnderlaySnapEndpoint => 'Endpoint';

  @override
  String get architectUnderlaySnapMidpoint => 'Midpoint';

  @override
  String get architectUnderlaySnapCenter => 'Center';

  @override
  String get architectUnderlaySnapNearest => 'On Entity';

  @override
  String get architectUnderlayPresetOrigin => 'Origin (0,0)';

  @override
  String get architectUnderlayPresetCenter => 'Drawing Center';

  @override
  String get architectUnderlayInsertionPrompt =>
      'Click on drawing to place the CAD underlay';

  @override
  String get architectUnderlayInsertionConfirm => 'Place Underlay';

  @override
  String get architectUnderlayInsertionCancel => 'Cancel Placement';

  @override
  String get architectUnderlayPlacedSuccess =>
      'CAD underlay positioned successfully';

  @override
  String get architectUnderlayDrag => 'Move with Snap';

  @override
  String get architectUnderlayDragTooltip =>
      'Move underlay by picking a base point and snapping to drawing';

  @override
  String get architectUnderlayPickBasePoint =>
      'Select base reference point on underlay';

  @override
  String get architectUnderlayPickTargetPoint =>
      'Snap to drawing location to position underlay';

  @override
  String get architectUnderlayDragSuccess =>
      'Underlay repositioned successfully';

  @override
  String architectUnderlayCandidate(String fileName) {
    return 'Underlay: $fileName';
  }

  @override
  String get architectUnderlayBasePoint => 'Base Point';

  @override
  String get architectUnderlaySelected => 'Underlay selected';

  @override
  String get architectUnderlayPositionAction => 'Position';

  @override
  String get architectUnderlayPositionTooltip =>
      'Position underlay by selecting a reference point and moving to location';

  @override
  String get architectUnderlayHide => 'Hide';

  @override
  String get architectUnderlayHideTooltip =>
      'Hide this underlay from workspace';

  @override
  String get architectUnderlayHiddenNotice => 'Underlay hidden';

  @override
  String get architectUnderlayConverting => 'Converting & loading underlay...';

  @override
  String get commandIconPathway => 'Pathway with curb';

  @override
  String get commandIconVegetation => 'Vegetation & planting';

  @override
  String get architectCategoryLandscape => 'Landscape';

  @override
  String get architectToolTerrain => 'Terrain';

  @override
  String get architectToolPathway => 'Pathway';

  @override
  String get architectToolVegetation => 'Planting';

  @override
  String get architectToolSiteFence => 'Site fence';

  @override
  String get architectTerrainPropertiesTitle => 'Terrain properties';

  @override
  String get architectTerrainLandscapeUnderlay => 'Landscape underlay';

  @override
  String get architectTerrainLandscapeUnderlayNone => 'No link';

  @override
  String get architectTerrainLandscapeUnderlayHint =>
      'Moving this underlay in plan also moves the existing and proposed terrain and all Site Plan landscape objects.';

  @override
  String get architectTerrainStateExisting => 'Existing';

  @override
  String get architectTerrainStateProposed => 'Proposed';

  @override
  String get architectTerrainStateExistingFull => 'Existing terrain';

  @override
  String get architectTerrainStateProposedFull => 'Proposed terrain';

  @override
  String get architectTerrainModeBoundary => 'Boundary';

  @override
  String get architectTerrainModeContour => 'Contour';

  @override
  String get architectTerrainModeSpot => 'Spot Z';

  @override
  String get architectTerrainModePad => 'Flat pad';

  @override
  String get architectTerrainPads => 'Flat pads';

  @override
  String get architectTerrainPadHost => 'Host terrain';

  @override
  String get architectTerrainFromGeodesy => 'From G-TOPO';

  @override
  String get architectTerrainElevationLabel => 'Z=';

  @override
  String architectTerrainSyncedFromGeodesy(int count) {
    return 'Synced $count geodetic contours & points to Existing Terrain';
  }

  @override
  String get architectPathwayWidth => 'Width';

  @override
  String get architectPathwayCurb => 'Curb';

  @override
  String get architectPathwayCurbWidth => 'Curb W';

  @override
  String get architectPathwayCurbBoth => 'Both curbs';

  @override
  String get architectPathwayCurbLeft => 'Left curb';

  @override
  String get architectPathwayCurbRight => 'Right curb';

  @override
  String get architectPathwayCurbNone => 'No curb';

  @override
  String get architectPathwayMatStoneSlabs => 'Stone slabs';

  @override
  String get architectPathwayMatCobblePavers => 'Cobble pavers';

  @override
  String get architectPathwayMatTimberDecking => 'Timber decking';

  @override
  String get architectPathwayMatGravel => 'Crushed gravel';

  @override
  String get architectPathwayMatAsphalt => 'Asphalt';

  @override
  String get architectPathwayMatGrassGrid => 'Grass pavers';

  @override
  String get architectPathwayClosedPad => 'Plaza';

  @override
  String get architectPathwayRefLeft => 'Left edge';

  @override
  String get architectPathwayRefRight => 'Right edge';

  @override
  String get architectPathwayChained => 'Chain';

  @override
  String get architectPathwayFlip => 'Flip side';

  @override
  String get architectPathwaySteps => 'Steps';

  @override
  String get architectPathwayAutoSteps => 'Auto steps';

  @override
  String get architectPathwayAddSteps => 'Add steps';

  @override
  String get architectPathwayStepCount => 'Step count';

  @override
  String get architectPathwayTreadDepth => 'Tread depth';

  @override
  String get architectPathwayClearSteps => 'Remove steps';

  @override
  String get architectPathwaySelectChain => 'Select chain';

  @override
  String get architectPathwayNoSteepSlope =>
      'Slope is under 5%; no automatic steps needed';

  @override
  String get architectPlantDeciduousCanopy => 'Deciduous tree (branched)';

  @override
  String get architectPlantDeciduousMinimal => 'Deciduous tree (minimal)';

  @override
  String get architectPlantConiferPine => 'Conifer / Pine / Spruce';

  @override
  String get architectPlantColumnarCypress => 'Columnar Thuja / Cypress';

  @override
  String get architectPlantOrnamentalPalm => 'Ornamental / Palm';

  @override
  String get architectPlantShrubCluster => 'Shrub cluster';

  @override
  String get architectPlantTrimmedHedge => 'Trimmed hedge';

  @override
  String get architectVegetationModeSingle => 'Single';

  @override
  String get architectVegetationModeRow => 'Row';

  @override
  String get architectVegetationModeHedge => 'Hedge';

  @override
  String get architectVegetationCrownDiameter => 'D=';

  @override
  String get architectVegetationHeight => 'H=';

  @override
  String get architectVegetationRowSpacing => 'Step';

  @override
  String get architectFencePresetPiersAndSlats => 'Piers + horizontal boards';

  @override
  String get architectFencePresetGabionFence => 'Gabion fence';

  @override
  String get architectFencePresetGabionRetaining => 'Gabion retaining wall';

  @override
  String get architectFencePresetModernLouvers => 'Modern louver fence';

  @override
  String get architectFencePresetClassicIron => 'Classic wrought iron + piers';

  @override
  String get architectFencePresetRcRetaining => 'RC retaining wall';

  @override
  String get architectFenceHeight => 'H=';

  @override
  String get architectFenceThickness => 'B=';

  @override
  String get architectFencePierSpacing => 'Span';

  @override
  String get architectFenceSlopeStepped => 'Stepped';

  @override
  String get architectFenceSlopeSloped => 'Sloped';

  @override
  String get architectLayerTerrainExisting => 'Existing Terrain';

  @override
  String get architectLayerTerrainProposed => 'Proposed Terrain';

  @override
  String get architectLayerPathways => 'Pathways & Curbs';

  @override
  String get architectLayerVegetation => 'Vegetation & Site';

  @override
  String get architectToolContour => 'Contours';

  @override
  String get architectTerrainModeHole => 'Hole';

  @override
  String get architectTerrainDatum => 'Datum ±0.00';

  @override
  String get architectTerrainDatumDialogTitle =>
      'Geodetic Datum for ±0.00 Level';

  @override
  String get architectTerrainAbsoluteElevation => 'Absolute elevation';

  @override
  String get architectTerrainRelativeElevation => 'Relative elevation';

  @override
  String get architectTerrainPadRelativeElevation => 'Elevation from ±0.00';

  @override
  String get architectPlantArtisticLowPoly => 'Artistic Low-Poly tree';

  @override
  String get architectTerrainContourMajor => 'Major contour';

  @override
  String get architectTerrainContourClosed => 'Closed loop';

  @override
  String get architectToolStreet => 'Street / Road';

  @override
  String get architectStreetRoadWidth => 'Carriageway';

  @override
  String get architectStreetSidewalkLeft => 'Left sidewalk';

  @override
  String get architectStreetSidewalkRight => 'Right sidewalk';

  @override
  String get architectStreetMarkings => 'Markings';

  @override
  String get architectStreetMarkingDashed => 'Dashed';

  @override
  String get architectStreetMarkingSolid => 'Solid';

  @override
  String get architectStreetMarkingDoubleSolid => 'Double solid';

  @override
  String get architectStreetMarkingNone => 'None';

  @override
  String get architectStreetCurb => 'Curb';

  @override
  String get architectLayerStreets => 'Streets & Sidewalks';

  @override
  String get homeModules => 'Modules';

  @override
  String get moduleAioViewer => 'Viewer';

  @override
  String get moduleArchitectStudio => 'Architect';

  @override
  String get moduleStructuralBim => 'Structure';

  @override
  String get architectBlankWorkspace => 'Blank Canvas';

  @override
  String get structuralNewProject => 'New Structural Project';

  @override
  String get architectProjectsTitle => 'Architectural Projects';

  @override
  String get structuralProjectsTitle => 'Structural Projects';

  @override
  String get architectWizardAddOverlay => 'Add CAD Overlay';

  @override
  String get architectWizardChangeOverlay => 'Change Overlay';

  @override
  String get architectWizardRemoveOverlay => 'Remove Overlay';

  @override
  String get architectWizardStoreyOverlay => 'CAD Overlay';

  @override
  String get architectNoProjects =>
      'No architectural projects yet. Create a new project or start with a blank drawing.';

  @override
  String get structuralNoProjects =>
      'No structural projects yet. Create a new project to start structural and seismic modeling.';

  @override
  String get architectLineContinue => 'Continue';

  @override
  String get architectLineContinueTooltip =>
      'Continue drafting from the end point';

  @override
  String get architectWallCurve => 'Curve Wall';

  @override
  String get architectWallCurveTooltip =>
      'Convert straight wall into an arc wall';

  @override
  String get architectLineCurve => 'Curve Line';

  @override
  String get architectPolylineCurveSegment => 'Curve Segment';

  @override
  String get architectSplineClose => 'Close Spline';

  @override
  String get architectSplineOpen => 'Open Spline';

  @override
  String get architectChamferFilletSelectSecond =>
      'Select second element for fillet / chamfer';

  @override
  String get architectMirrorKeepOriginal => 'Keep original';

  @override
  String get architectPreserveWallPosition => 'Keep position';

  @override
  String get architectEdgeExtendHint =>
      'Extend adjacent sides while keeping their angles.';

  @override
  String get architectEdgeExtend => 'Extend sides';

  @override
  String get architectCornerEdits => 'Corners';

  @override
  String get bimExactDistanceInputHelp =>
      'Tap the value to enter an exact distance.';

  @override
  String get architectPolygonAngleUnlockHelp =>
      'Keep adjacent side angles. Tap to allow angle changes.';

  @override
  String get architectPolygonAngleLockHelp =>
      'Tap to keep adjacent side angles when moving this edge.';

  @override
  String get architectPolygonAngleLocked => 'Angles locked';

  @override
  String get architectPolygonAngleFree => 'Angles free';

  @override
  String architectSlabNumber(int number) {
    return 'Slab $number';
  }

  @override
  String get architectEllipseFirstRadius => 'First radius';

  @override
  String get architectEllipseSecondRadius => 'Second radius';

  @override
  String get architectEllipsePickCenter => 'Pick centre';

  @override
  String get architectEllipsePickFirstAxis => 'Pick first semi-axis';

  @override
  String get architectEllipsePickSecondAxis => 'Pick second semi-axis';

  @override
  String get architectUnderlayUnavailable => 'Underlay file unavailable';

  @override
  String get architectCopyDialogTitle => 'Copy between storeys';

  @override
  String get architectCopyFrom => 'From';

  @override
  String get architectCopyWhat => 'Elements';

  @override
  String get architectCopyTo => 'To';

  @override
  String get architectCopyAll => 'All';

  @override
  String get architectCopyAbove => 'Above';

  @override
  String get architectCopyNone => 'None';

  @override
  String get architectCopyScopeAll => 'Entire storey';

  @override
  String architectCopyScopeSelection(int count) {
    return 'Selected ($count)';
  }

  @override
  String get architectCopySettings => 'Settings';

  @override
  String get architectCopyReplace => 'Replace';

  @override
  String get architectCopyMerge => 'Add';

  @override
  String get architectCopyWallHeights => 'Fit wall heights';

  @override
  String get architectCopyLevelMarkers => 'Update levels';

  @override
  String get architectCopyGroups => 'Keep groups';

  @override
  String get architectCopyNewStoreys => 'New storeys';

  @override
  String get architectCopyTargetsEmpty =>
      'Add a storey to choose a destination.';

  @override
  String architectCopySummary(int elements, int storeys) {
    String _temp0 = intl.Intl.pluralLogic(
      elements,
      locale: localeName,
      other: '$elements elements',
      one: '1 element',
    );
    String _temp1 = intl.Intl.pluralLogic(
      storeys,
      locale: localeName,
      other: '$storeys storeys',
      one: '1 storey',
    );
    return '$_temp0 → $_temp1';
  }

  @override
  String architectCopyReplaceImpact(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count existing elements will be replaced.',
      one: '1 existing element will be replaced.',
    );
    return '$_temp0';
  }

  @override
  String get architectCopyBatchInvalid =>
      'Enter a whole number from 1 to 100 and a height greater than zero.';

  @override
  String get architectCopyAction => 'Copy';

  @override
  String architectCopyStoreyName(int number) {
    return 'Storey $number';
  }

  @override
  String get architectCopyNewStoreysHelp =>
      'New storeys are created when you copy, including those not selected as destinations.';

  @override
  String architectCopyNewStoreysSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Creates $count new storeys',
      one: 'Creates 1 new storey',
    );
    return '$_temp0';
  }

  @override
  String get architectStoreyReturnDrawing => 'Back to drawing';

  @override
  String get architectStoreyAdd => 'Add storey';

  @override
  String get architectStoreyAddSeveral => 'Add several';

  @override
  String get architectStoreyEdit => 'Edit storey';

  @override
  String get architectStoreyNameRequired => 'Enter a name.';

  @override
  String get architectStoreyHeightInvalid =>
      'Enter a height greater than zero.';

  @override
  String get architectStoreyLevelsHelp =>
      'Changing the height updates the storeys above.';

  @override
  String get architectStoreyRoofAuto =>
      'The roof level follows the highest storey.';

  @override
  String get architectUnderlayOriginalColors => 'Original colors';

  @override
  String get architectUnderlayAdd => 'Add';

  @override
  String get architectUnderlayAddTooltip =>
      'Add a DWG, DXF, PDF, KCAD, or image underlay';

  @override
  String get architectRasterChooseUnderlay => 'Select underlay';

  @override
  String get architectUnderlaySettings => 'Settings';

  @override
  String get architectUnderlayShow => 'Show';

  @override
  String get architectUnderlayCrop => 'Crop';

  @override
  String get architectCadImportTitle => 'Import CAD underlay';

  @override
  String get architectCadReplaceTitle => 'Replace CAD underlay';

  @override
  String get architectCadImportAccept => 'Import';

  @override
  String get architectCadReplaceAccept => 'Replace';

  @override
  String get architectCadScaleAuto => 'Automatic';

  @override
  String get architectCadScaleCurrent => 'Current';

  @override
  String get architectCadScaleFromFile => 'Units from file';

  @override
  String get architectCadUnitsPerMeter => 'Drawing units per metre';

  @override
  String get architectCadScaleEstimated => 'Units estimated from drawing size';

  @override
  String get architectCadOrientation => 'Match CAD orientation';

  @override
  String get architectCadOrientationHelp =>
      'Check alignment with existing walls and grids before changing orientation.';

  @override
  String get architectCadImportEmpty => 'The file has no model-space geometry.';

  @override
  String get architectUnderlayShowCrop => 'Enable crop';

  @override
  String get architectUnderlayHideCrop => 'Disable crop';

  @override
  String get architectUnderlayRemoveCrop => 'Clear crop';

  @override
  String get architectUnderlayRectangleCrop => 'Rectangle';

  @override
  String get architectUnderlayPolygonCrop => 'Polygon';

  @override
  String get architectUnderlayHideObjects => 'Hide objects';

  @override
  String get architectMaskHideArea => 'Hide area';

  @override
  String get architectMaskEditCrop => 'Edit crop';

  @override
  String get architectMaskRectangleHint => 'Pick two opposite corners.';

  @override
  String get architectMaskGripHint =>
      'Pick a grip, then pick its new position. Tap inside a different area to select it.';

  @override
  String get architectUnderlayUnsupportedFormat => 'Unsupported file type';

  @override
  String get architectUnderlayOriginalLineweights => 'Original lineweights';

  @override
  String get architectUnderlayRotationStart => 'Pick segment start';

  @override
  String get architectUnderlayRotationEnd => 'Pick segment end';

  @override
  String get architectUnderlayAlignAuto => 'Auto';

  @override
  String get architectUnderlayAlignHorizontal => 'Horizontal';

  @override
  String get architectUnderlayAlignVertical => 'Vertical';

  @override
  String get architectUnderlayRotatePlus90 => '+90°';

  @override
  String architectUnderlayRotationReview(String angle) {
    return 'Aligned ($angle°) — review and apply';
  }

  @override
  String get architectUnderlayKindGeodetic => 'Geodetic';

  @override
  String get architectUnderlayKindTechnical => 'Technical';

  @override
  String get architectUnderlayDisciplineLabel => 'Discipline';

  @override
  String get architectUnderlayDisciplineGeneral => 'General';

  @override
  String get architectUnderlayDisciplineStructural => 'Structural';

  @override
  String get architectUnderlayDisciplinePlumbing => 'Plumbing';

  @override
  String get architectUnderlayDisciplineElectrical => 'Electrical';

  @override
  String get architectUnderlayDisciplineHvac => 'HVAC';

  @override
  String get architectUnderlayDisciplineArchitectural => 'Architectural';

  @override
  String get architectUnderlayChooseCad => 'Select technical CAD underlay';

  @override
  String get architectUnderlayAddGeodeticTooltip =>
      'Add geodetic survey underlay for Site Plan';

  @override
  String get architectUnderlayAddTechnicalTooltip =>
      'Add technical underlay (Structural, Plumbing, Electrical, etc.)';

  @override
  String get architectStoreyManagerTitle => 'Storeys';

  @override
  String get architectComponentReplace => 'Replace';

  @override
  String get architectComponentReplaceHelp =>
      'Replace from the library, keeping position and rotation.';

  @override
  String get architectComponentPlacementHelp =>
      'Tap to position, then confirm to place. Tap Object again to finish; select an object to move it.';

  @override
  String get stairTotalWidth => 'Total stair width';

  @override
  String get architectVisibilityUnderlays => 'Underlays';

  @override
  String get architectGridAddBay => 'Add bay';

  @override
  String get architectGridRemoveBay => 'Remove last bay';

  @override
  String get architectWizardCreatingProject => 'Creating project...';

  @override
  String get architectWizardLoadingUnderlay => 'Loading underlay...';

  @override
  String get architectHatchDeleteConfirmTitle => 'Delete hatch pattern';

  @override
  String architectHatchDeleteConfirmPrompt(String name) {
    return 'Delete custom hatch pattern \"$name\"?';
  }

  @override
  String get architectHatchPatternDeleted => 'Custom hatch pattern deleted.';

  @override
  String architectDecorativeDeleteConfirm(String name) {
    return 'Delete custom 3D decorative element \"$name\"?';
  }

  @override
  String get architectDecorativeDeleted =>
      'Custom 3D decorative element deleted.';

  @override
  String get architectFactoryPresetProtected =>
      'Built-in factory presets cannot be deleted.';

  @override
  String get architectBackToPlan => 'Back to plan';

  @override
  String get architectView3DShort => '3D';

  @override
  String get architectExitProjectTitle => 'Exit project?';

  @override
  String get architectExitProjectMessage =>
      'Your project is saved automatically. Do you want to exit?';

  @override
  String get architectExitProjectUnattachedMessage =>
      'This temporary workspace is not linked to a saved project. Do you want to exit?';

  @override
  String get architectExitProjectConfirm => 'Exit';

  @override
  String get architectCategoryStairs => 'Stairs';

  @override
  String get stairQuickFlightWidth => 'Flight';

  @override
  String get stairQuickTotalWidth => 'Total';

  @override
  String get stairQuickOuterDiameter => 'Outer Ø';

  @override
  String get stairQuickLanding => 'Landing';

  @override
  String get stairQuickTread => 'Step b';

  @override
  String get stairQuickRiser => 'Step h';

  @override
  String stairQuickStepsCount(int count) {
    return '$count steps';
  }

  @override
  String get stairLandingOffset => 'Flight offset';

  @override
  String get stairLandingOffsetHelp =>
      'On a U-shaped stair, each flight moves by the entered distance in opposite directions. The stagger between the flights is twice that distance.';

  @override
  String get stairManualLandingOffset => 'Landing stagger';

  @override
  String get stairManualLandingOffsetHelp =>
      'Moves the next flight along its axis and keeps the steps the same size. Zero aligns the two flights at the landing.';

  @override
  String stairNumberedLandingOffset(int number) {
    return 'Landing $number stagger';
  }

  @override
  String stairTargetRisersProgress(int drawn, int target) {
    return '$drawn/$target steps';
  }

  @override
  String stairRiserRangeWarning(int min, int max) {
    return 'Riser height outside $min–$max cm';
  }

  @override
  String get stairQuickHeight => 'Height H';

  @override
  String stairQuickWellGap(String gap) {
    return 'Well: $gap';
  }

  @override
  String get stairQuickLandingOffset => 'Offset';

  @override
  String get architectExportDwgViews => 'DWG drawings';

  @override
  String get architectExportDwgSheets => 'DWG sheets';

  @override
  String get architectExportGeodetic => 'Geodetic coordinates';

  @override
  String get architectExportGeodeticHint =>
      'Export plans at the original survey position for CAD/geodesy import';

  @override
  String get architectSiteSetbackClearance => 'Distance from setback line';

  @override
  String get architectSiteBoundaryClearance => 'Distance from parcel boundary';

  @override
  String get architectSiteClearanceEditHint =>
      'Tap to set exact clearance and shift the site';

  @override
  String get bimProjectExportStoreyDwg => 'Storey (DWG)';

  @override
  String get exportStructuralDwg => 'Storey (DWG)';

  @override
  String get exportStructuralDwgHint => 'Columns, walls, beams, slabs and axes';

  @override
  String get architectToolCeiling => 'Ceiling';

  @override
  String get architectLayerCeilings => 'Ceilings';

  @override
  String get architectCategoryCeilings => 'Suspended ceilings';

  @override
  String get architectCeilingArmstrong => 'Armstrong (Grid)';

  @override
  String get architectCeilingGypsum => 'Gypsum board';

  @override
  String get architectCeilingProfileT24 => 'T24 exposed grid';

  @override
  String get architectCeilingProfileT15 => 'T15 slim grid';

  @override
  String get architectCeilingProfileConcealed => 'Concealed grid';

  @override
  String get architectCeilingGypsumStandard => 'Standard';

  @override
  String get architectCeilingGypsumMoisture => 'Moisture-resistant';

  @override
  String get architectCeilingGypsumFire => 'Fire-resistant';

  @override
  String get architectCeilingGypsumAcoustic => 'Acoustic';

  @override
  String get architectCeilingPlan => 'Ceilings & MEP';

  @override
  String get architectCeilingPlanShort => 'Ceilings';

  @override
  String get architectFloorPlanShort => 'Floor';

  @override
  String get architectAddCeilingPlan => 'Add ceilings & MEP plan';

  @override
  String get architectRemoveCeilingPlan => 'Remove ceilings & MEP plan';

  @override
  String get architectCeilingDropLabel => 'Drop from upper slab';

  @override
  String get architectCeilingClearHeight => 'Clear height';

  @override
  String get architectCeilingPlenum => 'Plenum';

  @override
  String get architectCeilingBeamConflict => 'Beam conflict';

  @override
  String get architectCeilingModeRoom => 'Room';

  @override
  String get architectCeilingModePolygon => 'Polygon';

  @override
  String get architectCeilingCenterGrid => 'Center grid';

  @override
  String get architectCeilingPickOrigin => 'Grid origin';

  @override
  String get architectCeilingPickOriginHint =>
      'Tap to set the Armstrong grid origin';

  @override
  String get architectCeilingTileSize => 'Tile module';

  @override
  String get architectCeilingTileWidth => 'Tile width';

  @override
  String get architectCeilingTileLength => 'Tile length';

  @override
  String get architectCeilingGridAngle => 'Grid angle (°)';

  @override
  String get architectCeilingGridCentered => 'Symmetric centering';

  @override
  String get architectCeilingDoubleBoard => 'Double board (2×12.5 mm)';

  @override
  String get architectCeilingInsulation => 'Mineral wool above ceiling';

  @override
  String get architectCeilingInsulationThickness => 'Wool thickness';

  @override
  String get architectCeilingPanelThickness => 'Panel thickness';

  @override
  String get architectCeilingCarrierHeight => 'Carrier grid height';

  @override
  String get architectCeilingUpperSlab => 'Upper slab underside';

  @override
  String get architectCeilingUpperSlabEstimated =>
      'Estimated from storey height';

  @override
  String get architectCeilingElevation => 'Ceiling elevation';

  @override
  String get architectCeilingLabel => 'Plan text';

  @override
  String get architectCeilingAutomaticText => 'Restore automatic text';

  @override
  String architectCeilingGridLabel(int width, int length) {
    return 'Grid $width×$length';
  }

  @override
  String get architectCeilingShowLabel => 'Show designation';

  @override
  String get architectCeilingShowElevation => 'Show H';

  @override
  String get architectCeilingPickRoomFailed =>
      'No enclosed room found. Check walls or switch to Polygon mode.';

  @override
  String get architectCeilingPlenumWarning =>
      'Plenum is negative: drop is smaller than ceiling construction.';

  @override
  String architectCeilingBeamConflictDetails(Object count) {
    return 'Clashes with $count overhead beam(s).';
  }

  @override
  String get architectCeilingAnchorUpperSlab => 'From upper slab (Δh)';

  @override
  String get architectCeilingAnchorClearHeight => 'From finished floor (H)';

  @override
  String get architectCeilingClearHeightLabel =>
      'Clear height from finished floor (H)';

  @override
  String get architectCeilingUnderRoof => 'Roof underside (auto-trimmed)';

  @override
  String get architectCeilingFreeSpace => 'Open / free space';

  @override
  String get architectCeilingRoofClearance => 'Min clearance to roof';

  @override
  String get architectCeilingClippedWarning =>
      'Ceiling elevation is above the roof underside and gets completely trimmed.';

  @override
  String get architectCeilingSectionToUpper => 'To upper slab';

  @override
  String get architectCeilingSectionToRoof => 'To roof';

  @override
  String get architectCeilingSectionToFloor => 'To finished floor';

  @override
  String get architectTerrainModeBoundaryRect => 'Rectangle';

  @override
  String get architectTerrainModePickContour => 'Pick Contour';

  @override
  String get architectTerrainCreateProposed => 'Create Proposed';

  @override
  String get architectTerrainEditElevation => 'Edit Z';

  @override
  String get architectTerrainPickContourHint =>
      'Hold & aim with the pointer over a CAD underlay contour';

  @override
  String get architectTerrainNoUnderlayHint =>
      'Import a CAD underlay (DXF/DWG) first to pick contours';

  @override
  String get architectTerrainCreateBoundaryFirst =>
      'Draw the Terrain outer boundary first';

  @override
  String get architectTerrainContourElevationTitle => 'Contour Elevation';

  @override
  String get architectTerrainContourPropertiesTitle => 'Contour properties';

  @override
  String get architectTerrainSpotElevationTitle => 'Spot Elevation';

  @override
  String get architectTerrainSpotPropertiesTitle => 'Spot elevation properties';

  @override
  String get architectTerrainNoContourAtPoint =>
      'No contour curve found under pointer';

  @override
  String get architectTerrainProposedCloned =>
      'Proposed terrain created from Existing';

  @override
  String get architectSplineTraceContour => 'Auto-trace';

  @override
  String get architectSplineTraceContourHint =>
      'Hold & aim over a CAD underlay contour, curve, or enclosed room';

  @override
  String get architectSplineNoContourAtPoint =>
      'No contour found under pointer';

  @override
  String get architectSplineTraceReady => 'Trace contour';

  @override
  String get checkNameColumnAxial => 'Axial load';

  @override
  String get checkNameSeismicAxial => 'Seismic axial';

  @override
  String get checkNamePunching => 'Punching';

  @override
  String get checkNameSlabDeflection => 'Deflection';

  @override
  String get checkNameSlabBending => 'Slab bending';

  @override
  String get checkLevelOk => 'Within limit';

  @override
  String get checkLevelNear => 'Near limit';

  @override
  String get checkLevelOver => 'Over limit';

  @override
  String get checkLevelUnknown => 'Not evaluated';

  @override
  String get checkStale => 'Outdated';

  @override
  String get checkRunning => 'Checking…';

  @override
  String get checkPreliminary =>
      'Preliminary elastic estimate, not a code verification.';

  @override
  String checkAssumptionColumn(String ratio, String limit) {
    return 'Capacity with e0 = max(h/30, 20 mm), reinforcement $ratio %. Seismic limit ν_d ≤ $limit.';
  }

  @override
  String checkAssumptionWall(String ratio, String limit) {
    return 'Capacity with e0 = max(t/30, 20 mm), reinforcement $ratio %. Seismic limit ν_d ≤ $limit.';
  }

  @override
  String checkAssumptionPunching(String ratio) {
    return 'Control perimeter at 2d, clipped at slab edges and openings. Slab reinforcement $ratio % assumed.';
  }

  @override
  String checkAssumptionDeflection(String factor, String ratio) {
    return 'Elastic deflection × $factor for creep and cracking, limit L/$ratio, L = twice the distance to the nearest support.';
  }

  @override
  String checkAssumptionBending(String radius) {
    return 'Design moment averaged over $radius m against the section capacity of the slab.';
  }

  @override
  String checkUnsupportedArea(String area) {
    return 'No support: $area m²';
  }

  @override
  String get checkUnsupportedHint =>
      'This part of the slab has no supports. Add columns or walls under it.';

  @override
  String checkSlabReaction(String value) {
    return 'Slab load on this support: $value kN';
  }

  @override
  String checkAxialTotal(String value) {
    return 'Total axial load at this level: $value kN';
  }

  @override
  String get checkNotAvailable => 'Not available for this element';

  @override
  String get checkNameWallShear => 'Seismic shear';

  @override
  String get checkNameStoreyDrift => 'Storey drift';

  @override
  String get checkNameStoreyTorsion => 'Torsion';

  @override
  String checkAssumptionWallShear(String mag, String ratio) {
    return 'EC8 lateral force method with accidental torsion ±5 % and shear factor $mag. Horizontal web steel $ratio % assumed.';
  }

  @override
  String get checkAssumptionDrift =>
      'Cracked stiffness 0.5·E, EC8 §4.4.3.2 limit d_r·ν ≤ α·h.';

  @override
  String get checkAssumptionTorsion =>
      'Principal stiffness axes, shear-corrected walls, perimeter facades included. Limits: e0 ≤ 0.30·r and r ≥ l_s.';

  @override
  String get designParamsAction => 'Design data';

  @override
  String get designParamsTitle => 'Project design data';

  @override
  String get designParamsSeismicSection => 'Seismic zone (EC8)';

  @override
  String get designParamsAgLabel => 'Ground acceleration a_gR (g)';

  @override
  String get designParamsAgNotSet => 'Not set';

  @override
  String get designParamsAgCustom => 'Custom';

  @override
  String get designParamsSoilLabel => 'Soil class';

  @override
  String get designParamsSoilTooltipA => 'Rock or rock-like ground';

  @override
  String get designParamsSoilTooltipB =>
      'Very dense sand, gravel or stiff clay';

  @override
  String get designParamsSoilTooltipC =>
      'Dense to medium-dense sand, gravel or stiff clay';

  @override
  String get designParamsSoilTooltipD =>
      'Loose to medium cohesionless or soft cohesive soil';

  @override
  String get designParamsSoilTooltipE =>
      'Alluvial surface layer (5–20 m) over rock';

  @override
  String get designParamsImportanceLabel => 'Importance';

  @override
  String get designParamsSystemLabel => 'System';

  @override
  String get designParamsSystemAuto => 'Auto';

  @override
  String get designParamsSystemWall => 'Walls';

  @override
  String get designParamsSystemFrame => 'Frame';

  @override
  String get designParamsSystemDual => 'Dual';

  @override
  String get designParamsSystemLow => 'Low duct.';

  @override
  String get designParamsDriftLabel => 'Drift limit';

  @override
  String get designParamsDriftBrittle => 'Brittle (0.5%)';

  @override
  String get designParamsDriftDuctile => 'Ductile (0.75%)';

  @override
  String get designParamsDriftFree => 'Free (1.0%)';

  @override
  String get designParamsMaterialsSection => 'Concrete & loads';

  @override
  String get designParamsConcreteLabel => 'Concrete';

  @override
  String get designParamsDeadLabel => 'Dead G (kN/m²)';

  @override
  String get designParamsLiveLabel => 'Live Q (kN/m²)';

  @override
  String get designParamsFacadeLabel => 'Facade (kN/m)';

  @override
  String get designParamsApply => 'Apply';

  @override
  String designParamsSpectrumSource(String source, String q) {
    return 'Spectrum: $source · q = $q';
  }

  @override
  String get checkBuildingAction => 'Check';

  @override
  String get checkBuildingTitle => 'Building check';

  @override
  String get checkRunFullButton => 'Full check (0.25 m)';

  @override
  String checkFullDoneBadge(int ms) {
    return '0.25 m · $ms ms';
  }

  @override
  String checkLiveDoneBadge(int ms) {
    return '0.50 m · $ms ms';
  }

  @override
  String get checkSummaryColumns => 'Columns';

  @override
  String get checkSummaryWalls => 'Walls';

  @override
  String get checkSummarySlabs => 'Slabs';

  @override
  String get checkSummaryTorsion => 'Torsion';

  @override
  String get checkSummarySeismicUnset =>
      'Set seismic zone for wall shear & drift';

  @override
  String checkSummaryBaseShear(String fb, String t1, String mass) {
    return 'Base shear F_b: $fb kN · T₁: $t1 s · Mass: $mass t';
  }

  @override
  String get checkNeeds3dWarning =>
      'Simplified method is indicative only — 3D modal analysis recommended.';

  @override
  String get checkTorsionAdviceEcc =>
      'Shift wall stiffness toward the centre of mass.';

  @override
  String get checkTorsionAdviceFlex =>
      'Add perimeter shear walls on opposite sides to increase torsional stiffness.';

  @override
  String get checkSummaryAttentionList => 'Elements needing attention';

  @override
  String get checkSummaryAllOk =>
      'All evaluated elements are within preliminary limits.';

  @override
  String get checkSummaryNoElements =>
      'Place slabs, columns or walls to run checks.';

  @override
  String get architectImportProject => 'Import Project (ZIP)';

  @override
  String get architectImportProjectShort => 'Import (ZIP)';

  @override
  String get architectImportProjectPreparing => 'Importing project package…';

  @override
  String architectImportProjectSuccess(String name) {
    return 'Project imported: $name';
  }

  @override
  String get architectImportProjectInvalidArchive =>
      'Invalid or corrupted ZIP archive.';

  @override
  String get architectImportProjectMissingManifest =>
      'This archive is not a valid architectural project package.';

  @override
  String get architectImportProjectUnsupportedType =>
      'Only architectural project packages (.zip) can be imported here.';

  @override
  String get architectImportProjectIntegrityFailed =>
      'Package integrity check failed or referenced assets are missing.';

  @override
  String architectImportProjectFailed(String error) {
    return 'Import failed: $error';
  }

  @override
  String get architectTerrainContourInterval => 'Contour Interval';

  @override
  String get architectTerrainContourIntervalShort => 'Δh';

  @override
  String get architectTerrainContourIntervalHint =>
      'Vertical elevation step (Δh) between contours. 0.00 = auto-calculated after 2 contours.';

  @override
  String get architectTerrainEdgeTransition => 'Edge transition';

  @override
  String get architectTerrainEdgeMatchExisting => 'Match existing';

  @override
  String get architectTerrainEdgeSlope => 'Batter slope';

  @override
  String get architectTerrainEdgeRetainingWall => 'Retaining wall';

  @override
  String get architectTerrainEdgeAutomatic => 'Automatic';

  @override
  String get architectTerrainSelectedPadEdge => 'Selected edge';

  @override
  String architectTerrainEdgeAutomaticHint(String height) {
    return 'Uses a slope up to $height when it fits. Select an edge in plan to override its transition.';
  }

  @override
  String get architectTerrainSlopeRatio => 'Slope ratio (1:H)';

  @override
  String get architectSiteOrientBuilding => 'Orient building';

  @override
  String get architectSiteOrientBuildingTooltip =>
      'Pick a site edge to straighten floor plans while keeping Site Plan on True North';

  @override
  String get architectSiteOrientStartHint => 'Tap start of alignment edge';

  @override
  String get architectSiteOrientEndHint => 'Tap end of alignment edge';

  @override
  String get architectSiteOrientReviewHint =>
      'Use 90° to choose floor-plan up direction';

  @override
  String get architectSiteOrientRotate90 => '90°';

  @override
  String get architectSiteOrientRetry => 'Reset';

  @override
  String get architectSiteOrientViewTrueNorth => 'North';

  @override
  String get architectSiteOrientViewProjectNorth => 'Building';

  @override
  String get architectSiteOrientToggleTooltip =>
      'Switch Site Plan view between True North and Building orientation';

  @override
  String get architectSiteOrientExistingBuildingTitle =>
      'Existing building geometry';

  @override
  String get architectSiteOrientExistingBuildingBody =>
      'Keep the building in place relative to the parcel or keep it in place on the floor plan.';

  @override
  String get architectSiteOrientSiteOnly => 'Keep floor plan position';

  @override
  String get architectSiteOrientWithBuilding => 'Keep position on parcel';

  @override
  String architectSiteOrientApplied(String angle) {
    return 'Building aligned (North $angle°)';
  }

  @override
  String get architectSheetOrientation => 'Orientation';

  @override
  String get architectSheetOrientationProjectNorth => 'Project North';

  @override
  String get architectSheetOrientationTrueNorth => 'True North';

  @override
  String get architectSheetOrientationCustom => 'Custom angle';

  @override
  String get architectUnderlayShareGround => 'Show on storeys ≤ ±0.00';

  @override
  String get architectWallMoveExactDistance => 'Exact distance';

  @override
  String get architectWallMoveExactDistanceHint =>
      'Distance from the pre-drag position along the move direction. Use ± to reverse.';

  @override
  String get architectUnderlayEditOrientation => 'Edit orientation';

  @override
  String get architectUnderlayResetOrientation => 'Reset orientation';

  @override
  String get architectSiteOrientResetDone => 'Orientation reset';

  @override
  String get appInfoOverviewSummary =>
      'A fast, offline viewer engineered for CAD, 3D engineering models, PCB Gerber packages, vector graphics, and standard office documents.';

  @override
  String get appInfoLicensingSectionTitle => 'Licensing & Third-Party Notices';

  @override
  String get appInfoCopyrightNotice => '© 2026 KoTo. All rights reserved.';

  @override
  String get appInfoAcadrustNotice =>
      'DWG engine powered by acadrust (MPL-2.0)';

  @override
  String get appInfoOpenJpegNotice =>
      'JPEG 2000 DICOM decompression powered by OpenJPEG (2-Clause BSD)';

  @override
  String get appInfoOfflinePrivateNotice =>
      'No cloud dependencies • 100% Offline & Private';

  @override
  String get architectWizardSiteUnderlay => 'Site plan underlay (Surveyor)';

  @override
  String get architectWizardAddSiteOverlay => 'Add geodetic underlay';

  @override
  String get architectPathwayDraftSharp => 'Sharp';

  @override
  String get architectPathwayDraftCorner => 'Corner';

  @override
  String get architectPathwayCurveSegment => 'Curve pathway';

  @override
  String get architectPathwayFlipTooltip =>
      'Flip pathway side across leading line';

  @override
  String get architectPathwayStopTooltip => 'Finish pathway';

  @override
  String get architectPathwaySharpCornerTooltip => 'Sharp corner at bends';

  @override
  String get architectPathwayDrawingMode => 'Pathway mode';

  @override
  String get architectPathwaySlopePercent => 'Slope (%)';

  @override
  String architectPathwaySlopeAutoHint(String slope) {
    return 'Auto (terrain): $slope%';
  }

  @override
  String get architectPathwaySlopeAutoReset => 'Terrain';

  @override
  String architectPathwaySlopeSummary(String length, String rise) {
    return 'Length $length · Rise $rise';
  }

  @override
  String get architectPathwayMaterialLabel => 'Paving material';

  @override
  String get architectPathwayThickness => 'Thickness';

  @override
  String get architectPathwayCurbHeight => 'Curb H';

  @override
  String get architectPathwayElevationOffset => 'Ground offset';

  @override
  String get architectTextures => 'Textures';

  @override
  String get architectTextureInterior => 'Interior';

  @override
  String get architectTextureDefault => 'Default';

  @override
  String get architectTexturePlaster => 'Plaster';

  @override
  String get architectTextureBrick => 'Brick';

  @override
  String get architectTextureConcrete => 'Concrete';

  @override
  String get architectTextureOak => 'Oak';

  @override
  String get architectTextureCeramic => 'Ceramic tile';

  @override
  String get architectTextureStone => 'Stone';

  @override
  String get architectTextureClayTiles => 'Clay tiles';

  @override
  String get architectTextureSlate => 'Slate';

  @override
  String get architectTextureSeam => 'Standing seam';

  @override
  String get desktopInspectorTitle => 'Inspector';

  @override
  String get desktopInspectorTooltip => 'Toggle inspector panel (Ctrl+I)';

  @override
  String get desktopInspectorActiveTool => 'Active tool';

  @override
  String get desktopInspectorActiveStorey => 'Active storey';

  @override
  String desktopInspectorStoreyCounts(int walls, int columns, int slabs) {
    return '$walls walls · $columns cols · $slabs slabs';
  }

  @override
  String desktopInspectorSelectionCount(int count) {
    return '$count elements selected';
  }

  @override
  String get desktopInspectorNoSelectionHint =>
      'Select an element to inspect properties, or drag and drop a DWG, DXF, PDF, or image file onto the canvas.';

  @override
  String get desktopInspectorDropHint => 'Drag & drop DWG, DXF, PDF, or image';

  @override
  String get desktopInspectorDimensions => 'Dimensions';

  @override
  String get desktopInspectorActions => 'Actions';

  @override
  String get desktopStatusSnapShort => 'Snap';

  @override
  String desktopStatusSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String get architect3dSpotZHint =>
      'Tap Spot Z to edit, or tap terrain to add';

  @override
  String get architect3dSpotZMoveHint => 'Tap terrain to move Spot Z';

  @override
  String get architect3dLevelMoveHint => 'Tap 3D surface to move level mark';

  @override
  String get architectAxisAutoAlignExtents => 'Align Extents';

  @override
  String get architectAxisAutoAlignExtentsHelp =>
      'Automatically align parallel axis extents';

  @override
  String get architectAxisAlignPromptTitle => 'Align Axis?';

  @override
  String get architectAxisAlignPromptMessage =>
      'Align the new axis extents with parallel axes?';

  @override
  String get architectAxisAlignConfirm => 'Align';

  @override
  String get architectAxisKeepDrawn => 'Keep';

  @override
  String get architectAxisDistance => 'Axis Distance';

  @override
  String get architectAxisBubbleStart => 'Start Bubble';

  @override
  String get architectAxisBubbleEnd => 'End Bubble';

  @override
  String get architectAxesFromWalls => 'From Walls';

  @override
  String get projectRegistrySearch => 'Search projects';

  @override
  String get projectRegistryNoMatches => 'No matching projects';

  @override
  String get projectRegistryFilters => 'Filters';

  @override
  String get projectRegistryGroupByYear => 'Group by year';

  @override
  String get projectRegistrySettlement => 'City or town';

  @override
  String get projectRegistryCadastralId => 'Cadastral identifier';

  @override
  String get projectRegistryRequired => 'Required field';

  @override
  String get projectRegistryInvalidYear => 'Enter a four-digit year';

  @override
  String get projectRegistryStatus => 'Status';

  @override
  String get projectRegistryActive => 'Active';

  @override
  String get projectRegistryCompleted => 'Completed';

  @override
  String get projectRegistryArchived => 'Archived';

  @override
  String get projectRegistryDetails => 'Details';

  @override
  String get projectRegistryDocuments => 'Documents';

  @override
  String get projectRegistryIncoming => 'Incoming';

  @override
  String get projectRegistryWorking => 'Working';

  @override
  String get projectRegistryIssued => 'Issued';

  @override
  String get projectRegistryAttach => 'Attach file';

  @override
  String get projectRegistryEmptyDocuments => 'No attachments';

  @override
  String get projectRegistryOpenFailed => 'The file could not be opened.';

  @override
  String get projectRegistryAttachFailed =>
      'The file was not added to the dossier.';

  @override
  String get projectRegistrySaveFailed => 'The project details were not saved.';

  @override
  String get projectRegistryArchiveExport => 'Also save to dossier';

  @override
  String get projectRegistryArchiveExportFailed =>
      'The exported file was saved. Its dossier copy failed. You can attach the file from Documents.';
}

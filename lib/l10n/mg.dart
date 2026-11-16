/// Tous les textes affichés à l'écran, en malagasy.
///
/// Seuls les affichages sont traduits : les tables, colonnes et valeurs
/// enregistrées (ex. `Homme`, `Célibataire`) restent en français. Pour corriger
/// une traduction, modifier uniquement ce fichier.
abstract final class Mg {
  // ---- Général ----
  static const appName = 'Toby';
  static const save = 'Tehirizo';
  static const cancel = 'Aoka ihany';
  static const retry = 'Andramo indray';
  static const resume = 'Tohizo';
  static const next = 'Manohy';
  static const ok = 'Ekena';
  static const yes = 'Eny';
  static const no = 'Tsia';
  static const undo = 'Foano';
  static const undone = 'Voafafa';
  static const notProvided = 'Tsy voalaza';
  static const edit = 'Hanova';
  static String unexpected(Object e) => 'Nisy olana tsy nampoizina: $e';

  // ---- Fandraisana (accueil) ----
  static const scanCard = 'Skana karatra';
  /// Étiquette courte de la tuile ; le titre complet est [presentsTitle].
  static const presentNow = 'Mpiandry eto';
  static const trainings = 'Fiofanana';
  static const sick = 'Marary';
  static const goods = 'Fananana';
  static const send = 'Alefa';

  // ---- Fanamboarana (configuration) ----
  static const welcome = 'Tongasoa';
  static const welcomeVerse = '"Andraso ary ny ondriko". Jaona 1 : 16d';
  static const chooseToby = 'Fidio ny Tobinao';
  static const noToby = 'Tsy misy Toby azo fidiana.';
  static String sinoda(String? name, int number) =>
      name == null ? 'Sinoda $number' : '$name (Sinoda $number)';
  static const downloadTitle = 'Fakana ny angona';
  static const downloadInfo =
      'Indray mandeha ihany no atao izany ary mila internet. '
      'Mety haharitra minitra maromaro. Aza akatona ny application.';
  static String mpiandryCount(int n) => 'Mpiandry: $n';
  static String fiangonanaCount(int n) => 'Fiangonana: $n';

  // ---- Fahatongavan'ny mpiandry ----
  static const presentsTitle = 'Mpiandry eto ankehitriny';
  static const nonePresent = 'Tsy misy mpiandry eto.';
  static const seePresents = 'Jereo izay eto';
  static const mpiandryTitle = 'Mpiandry';
  static const tabNow = 'Eto ankehitriny';
  static const tabHistory = 'Tantara';
  static const historyEmpty = 'Mbola tsy misy tantara.';
  static const stayStill = 'Mbola eto';
  static String presentCardSince(String card, String date) =>
      'Karatra $card · tonga ny $date';
  static const absent = 'Tsy eto';
  static String presentSince(String date) => 'Eto hatramin\'ny $date';
  static String card(String number) => 'Karatra $number';
  static const recordEntry = 'Soraty ny fidirana';
  static const recordExit = 'Soraty ny fivoahana';
  static String entryRecorded(String name) =>
      'Voasoratra ny fidiran\'i $name';
  static String exitRecorded(String name) =>
      'Voasoratra ny fivoahan\'i $name';

  // ---- Skana ----
  static const scanHint =
      'Ataovy eo anoloan\'ny fakan-tsary ny QR code eo amin\'ny karatra.';
  static const typeNumber = 'Ataovy soratra ny laharana';
  static const torch = 'Jiro';
  static const cardNumber = 'Laharan\'ny karatra';
  static const cardNumberExample = 'Ohatra: 12/105';
  static const cardNumberFormat = 'Ohatra tokony hanoratana: 12/105';
  static String cameraUnavailable(String code) =>
      'Tsy azo ampiasaina ny fakan-tsary ($code). Ekeo ny fahazoan-dalana '
      'ao amin\'ny Fandrindrana ny finday, na soraty ny laharana amin\'ny '
      'bokotra eo ambony.';

  // ---- Hadisoana amin'ny skana / fahatongavana ----
  static const qrUnknown = 'Tsy fantatra ity QR ity';
  static const cardNumberInvalid = 'Tsy mety ny laharan\'ny karatra';
  static const mpiandryUnknown = 'Tsy fantatra ity mpiandry ity';
  static const alreadyPresent = 'Efa eto izy';
  static const noOpenEntry = 'Tsy misy fidirana mbola tsy nivoaka';
  static const exitAlreadyRecorded = 'Efa voasoratra ny fivoahana';

  // ---- Fiofanana ----
  static const noTrainings = 'Tsy misy fiofanana.';
  static const newTraining = 'Fiofanana vaovao';
  static const trainingTitle = 'Lohateny *';
  static const startDate = 'Daty nanombohana';
  static const endDate = 'Daty farany';
  static const pickDate = 'Fidio ny daty';
  static const ongoing = 'Mandeha ankehitriny';
  static String onDay(String d) => 'Ny $d';
  static String fromTo(String a, String b) => 'Ny $a hatramin\'ny $b';
  static String attendanceCount(int n) => '$n tonga';
  static const scanAttendance = 'Skano ny fahatongavana';
  static const scanOnlyDuring =
      'Azo atao ny skana rehefa mandeha ny fiofanana ihany.';
  static const noAttendance = 'Mbola tsy misy tonga.';
  static String dayHeader(String date, int n) => '$date · $n tonga';
  static String attendanceRecorded(String name) =>
      'Voasoratra ny fahatongavan\'i $name';
  static String alreadyToday(String name) => 'Efa voasoratra androany: $name';
  static const trainingTitleRequired = 'Tsy maintsy fenoina ny lohateny';
  static const endBeforeStart =
      'Tsy mety ho alohan\'ny daty nanombohana ny daty farany';
  static String notOngoing(String a, String b) =>
      'Tsy mandeha androany io fiofanana io (ny $a hatramin\'ny $b)';
  static const trainingLocked =
      'Tsy azo ovaina intsony, satria efa nanomboka ny fiofanana.';

  // ---- Marary ----
  static const newSick = 'Marary vaovao';
  static const filterPresent = 'Eto';
  static const filterExited = 'Nivoaka';
  static const filterAll = 'Rehetra';
  static const noSick = 'Tsy misy marary.';
  static const sickSearchHint = "Anaran'ny marary";
  static const sickNotFound = 'Tsy hita ny marary.';
  static const sickName = 'Anarana *';
  static const sickArrival = 'Daty nahatongavana *';
  static const sickAge = 'Taona';
  static const sickAddress = 'Adiresy';
  static const sickSex = 'Lahy na vavy';
  static const sickFamily = 'Fiainam-pianakaviana';
  static const sickChildren = 'Isan\'ny zanaka';
  static const sickJob = 'Asa';
  static const sickChurch = 'Fiangonana niaviana';
  static const sickMpandray = 'Mpandray (mandray fanasan\'ny Tompo)';
  static const sickDidService = 'Efa nanaovana asa';
  static const sickPlan = 'Dinika fandraisana';
  static const arrivedOnLabel = 'Tonga ny';
  static String ageYears(int n) => '$n taona';
  static String arrivedOn(String d) => 'tonga ny $d';
  static String stayedFromTo(String a, String b) => 'ny $a hatramin\'ny $b';
  static String exitedOn(String d) => 'Nivoaka ny $d';
  static const exitDate = 'Daty nivoahana';
  static const sickNameRequired = 'Tsy maintsy fenoina ny anarana';
  static const ageInvalid = 'Tsy mety ny taona';
  static const childrenInvalid = 'Tsy mety ny isan\'ny zanaka';
  static const arrivalFuture =
      'Tsy azo ho amin\'ny hoavy ny daty nahatongavana';
  static String exitBeforeArrival(String d) =>
      'Tsy azo alohan\'ny nahatongavana ny fivoahana ($d)';
  static const exitFuture = 'Tsy azo ho amin\'ny hoavy ny daty nivoahana';
  static const sickLocked =
      'Tsy azo ovaina intsony, satria efa nivoaka.';

  // Textes affichés pour les valeurs enregistrées (elles restent en français).
  static const male = 'Lahy';
  static const female = 'Vavy';
  static const single = 'Tsy manambady';
  static const married = 'Manambady';
  static const divorced = 'Nisaraka';
  static const widowed = 'Maty vady';

  /// Valeur enregistrée (`Homme`…) → texte affiché ; inconnu → tel quel.
  static String storedValue(String? stored) => switch (stored) {
        'Homme' => male,
        'Femme' => female,
        'Célibataire' => single,
        'Marié(e)' => married,
        'Divorcé(e)' => divorced,
        'Veuf(ve)' => widowed,
        _ => stored ?? '',
      };

  // ---- Fananana ----
  static const noPermanentGoods = 'Tsy misy fananana maharitra.';
  static const noNonPermanentGoods = 'Tsy misy fananana tsy maharitra.';
  static const permanent = 'Maharitra';
  static const nonPermanent = 'Tsy maharitra';
  static const newGood = 'Fananana vaovao';
  static const newPermanentGood = 'Fananana maharitra vaovao';
  static const newNonPermanentGood = 'Fananana tsy maharitra vaovao';
  static const goodName = 'Anarana *';
  static const goodDescription = 'Fanoritsoritana';
  static const donor = 'Anaran\'ny nanome';
  static const acquisitionDate = 'Daty nahazoana azy';
  static const entryDate = 'Daty nidirana *';
  static const clearDate = 'Fafana ny daty';
  static const goodNotFound = 'Tsy hita ny fananana.';
  static const typeLabel = 'Karazana';
  static const entryDateLabel = 'Daty nidirana';
  static const acquisitionUnknown = 'Tsy fantatra ny daty nahazoana azy';
  static String acquiredOn(String d) => 'Azo ny $d';
  static String enteredOn(String d) => 'tafiditra ny $d';
  static String returnedOn(String d) => 'naverina ny $d';
  static const recordReturn = 'Soraty ny famerenana';
  static const returnDate = 'Daty famerenana';
  static const goodNameRequired = 'Tsy maintsy fenoina ny anarana';
  static const acquisitionFuture =
      'Tsy azo ho amin\'ny hoavy ny daty nahazoana azy';
  static const entryFuture = 'Tsy azo ho amin\'ny hoavy ny daty nidirana';
  static const permanentCannotReturn =
      'Tsy azo averina ny fananana maharitra';
  static String returnBeforeEntry(String d) =>
      'Tsy azo alohan\'ny nidirana ny famerenana ($d)';
  static const returnFuture = 'Tsy azo ho amin\'ny hoavy ny daty famerenana';
  static const returnAlready = 'Efa voasoratra ny famerenana';
  static const goodLocked =
      'Tsy azo ovaina intsony, satria efa naverina.';

  // ---- Fifandraisana amin'ny mpizara ----
  static const apiKeyMissing =
      'Tsy hita ny fanalahidin\'ny mpizara (fanamboarana tsy feno)';
  static const accessDenied = 'Tsy neken\'ny mpizara (fanalahidy diso)';
  static String serverError(int code) => 'Olana amin\'ny mpizara ($code)';
  static String requestError(int code) => 'Nisy hadisoana ($code)';
  static const unreachable =
      'Tsy azo tratra ny mpizara na miadana loatra ny fifandraisana. '
      'Jereo ny internet dia andramo indray.';
  static const invalidCursor = 'Nisy olana tamin\'ny fakana ny angona';

  // ---- Alefa (synchronisation manuelle) ----
  static const syncTitle = 'Alefa';
  static const syncUpToDate = 'Efa voalefa daholo ny angona.';
  static String syncPending(int n) => 'Misy $n mbola tsy nalefa.';
  static const syncSending = 'Mandefa...';
  static String syncSuccess(int n) => 'Voalefa soamantsara ny $n.';
  static const syncHistory = 'Tantaran\'ny fandefasana';
  static const syncNoHistory = 'Mbola tsy nisy fandefasana.';
  static const statusSent = 'Voalefa';
  static const statusFailed = 'Tsy voalefa';
  static const statusPending = 'Miandry';
  static String attemptCount(int n) => n <= 1 ? 'Andrana 1' : 'Andrana $n';

  static const restoreButton = 'Restaurer';
  static const restoreConfirmTitle = "Hamerina ny angona?";
  static const restoreConfirmBody =
      "Hangalana avy any amin'ny serveur ny angona rehetra efa nalefan'ity "
      "Toby ity teo aloha, ohatra raha nanova finday na nametraka ny "
      "application indray. Tsy hamerina in-droa izay efa eto amin'ity "
      "finday ity.";
  static String restoreSuccess(int n) => n == 0
      ? "Tsy nisy angona azo averina."
      : 'Naverina soamantsara ny $n.';

  // ---- Mombamomba ny Toby (tantara, birao, ray aman-dreny, sary) ----
  static const aboutToby = 'Mombamomba ny Toby';
  static const historyTitle = 'Tantara';
  static const bureauTitle = 'Birao';
  static const leadersTitle = 'Ray aman-dreny';

  // -- Sary --
  static const photosTitle = 'Sary';
  static const takePhoto = 'Maka sary';
  static const pickFromGallery = "Avy amin'ny sary voatahiry";
  static const deletePhoto = 'Fafao';
  static const replacePhoto = 'Soloy';
  static const noPhotosYet = 'Mbola tsy misy sary miandry alefa.';
  static const tobyPhotoMaxReached =
      "Feno ny sary miandry alefa — alefao (Alefa) aloha ireo efa misy.";

  // -- Tantara --
  static const foundedDate = 'Niorenana';
  static const tobyAppellation = 'Anarany';
  static const bibleWord = "Tenin'Andriamanitra";
  static const feastDate = 'Isan-keritaona';
  static const feastDateHint = "Ohatra : alahady faharoa amin'ny volana oktobra";
  static const distinction = 'Mampiavaka';

  // -- Birao --
  static String biraoPoste(String poste) => switch (poste) {
        'filoha' => 'Filoha',
        'filoha_mpanampy' => 'Filoha mpanampy',
        'sekreterin_fivoriana' => "Mpitan-tsoratry ny fivoriana",
        'sekreterin_vola' => "Mpitan-tsoratry ny vola",
        'mpitahiry_vola' => 'Mpitahiry vola',
        'mpanolotsaina_1' => 'Mpanolotsaina 1',
        'mpanolotsaina_2' => 'Mpanolotsaina 2',
        _ => poste,
      };
  static const bureauEmpty = 'Mbola tsy voafenoina.';

  // -- Ray aman-dreny (champs communs Birao / dirigeant) --
  static const memberName = 'Anarana';
  static const memberChurch = 'Fitandremana';
  static const memberContact = 'Fifandraisana';
  static const memberIsMpitandrina = 'Mpitandrina';
  static const memberIsMpiandry = 'Mpiandry';

  static const noLeaders = 'Mbola tsy misy ray aman-dreny voasoratra.';
  static const newLeader = 'Ray aman-dreny vaovao';
  static const leaderStartDate = 'Daty nanombohana *';
  static const leaderEndDate = 'Daty niafarana';
  static const stillInOffice = 'Mbola eo amin\'ny raharaha';
  static String ledFromTo(String debut, String fin) => '$debut - $fin';
  static String ledSince(String debut) => "Nanomboka ny $debut";
  static const closeMandate = 'Mamarana ny raharaha';
  static const leaderNotFound = 'Tsy hita ny ray aman-dreny.';

  static const leaderNameRequired = "Tsy maintsy fenoina ny anarana";
  static const startDateFuture =
      "Tsy azo ho amin'ny hoavy ny daty nanombohana";
  static const endDateFuture = "Tsy azo ho amin'ny hoavy ny daty niafarana";
  static String leaderEndBeforeStart(String debut) =>
      "Tsy azo alohan'ny $debut ny daty niafarana";
  static const endAlreadyRecorded = 'Efa voasoratra ny daty niafarana';

  // ---- Fanavaozana ny angona (mpiandry/fiangonana) ----
  static const refreshTitle = "Fanavaozana ny angona";
  static const refreshInfo =
      "Alaina ihany ny mpiandry sy ny fiangonana vaovao na novaozina "
      "hatramin'ny fakana farany. Mila internet.";
  static const refreshAction = 'Avaozy';
  static const refreshInProgress = "Mizaha raha misy vaovao...";
  static String refreshLastDone(String date) => "Farany: $date";
  static const refreshNever = "Mbola tsy voavaozana";
  static String refreshDone(int n) =>
      n == 0 ? 'Tsy nisy vaovao.' : "Vaovao na novaozina: $n";
  static const refreshMpiandryLabel = 'Mpiandry';
  static const refreshFiangonanaLabel = 'Fiangonana';

  // ---- Adidy ----
  static const adidyTitle = 'Adidy';
  static const adidyTypes = 'Karazana adidy';
  static const newAdidyType = 'Karazana adidy vaovao';
  static const adidyTypeName = 'Anarana *';
  static const adidyTypeUnit = 'Singa (Ar, kg...)';
  static const adidyPeriodicite = 'Matetika';
  static const adidyCible = "Tanjona isan-taona *";
  static const adidyCibleLabel = 'Tanjona isan-taona';
  static const adidyCibleMensuelle = 'Tanjona isam-bolana *';
  static const adidyCibleMensuelleLabel = 'Tanjona isam-bolana';
  static const noAdidyTypes =
      "Mbola tsy misy karazana adidy voafaritra ho an'ity Toby ity.";
  static String periodiciteLabel(String p) => switch (p) {
        'journalier' => 'Isan\'andro',
        'mensuel' => 'Isam-bolana',
        'annuel' => 'Isan-taona',
        _ => p,
      };
  static const adidyTypeNameRequired = "Tsy maintsy fenoina ny anarana";
  static const adidyPeriodiciteInvalid = 'Matetika tsy ekena';
  static const adidyCibleInvalid = "Tsy maintsy mihoatra ny aotra ny tanjona";
  static const adidyTypeLocked =
      "Tsy azo ovaina intsony, satria efa misy vola naloa tamin'ity karazany ity.";
  static const adidyTypeRemove = 'Esory';
  static const adidyTypeRemoveConfirmTitle = "Esorina ity karazana ity?";
  static const adidyTypeRemoveConfirmBody =
      "Tsy ho hita intsony amin'ny lisitra sy ny skana ity karazana ity, "
      "fa ny tantaran'ny vola efa naloa tamin'ity dia mijanona daholo.";
  // Type en argent : ses versements entrent aussi dans le Financement.
  static const adidyTypeArgent = 'Vola (Ariary)';
  static const adidyTypeMarkArgent = 'Ataovy vola (Ariary)';
  static const adidyTypeMarkArgentConfirmTitle = 'Vola ve ity karazana ity?';
  static const adidyTypeMarkArgentConfirmBody =
      "Hiditra ho azy ao amin'ny Vola ny adidy haloa manomboka izao. "
      "Tsy ampidirina ireo efa naloa teo aloha. "
      "Tsy azo averina intsony izany.";
  static const adidyMontantInvalid = "Tsy maintsy mihoatra ny aotra ny vola/entana";
  static const adidyDateFuture = "Tsy azo ho amin'ny hoavy ny daty";
  static const adidyScanTitle = 'Adidin\'ny mpiandry';
  static const adidyNewVersement = 'Vaky adidy vaovao';
  static String adidyProgress(String paid, String target, String? unite) =>
      unite == null ? '$paid / $target' : '$paid / $target $unite';
  static const adidyReached = 'Vita ny tanjona';
  static const adidyAmount = 'Vola/entana natolotra *';
  static const noAdidyForMpiandry =
      "Mbola tsy misy karazana adidy voafaritra ho an'ny mpiandry.";

  // Mois concerné (versement mensuel) : distinct de la date réelle du
  // paiement — un versement de mars peut couvrir l'adidy de janvier.
  static const months = [
    'Janoary', 'Febroary', 'Martsa', 'Aprily', 'Mey', 'Jona', //
    'Jolay', 'Aogositra', 'Septambra', 'Oktobra', 'Novambra', 'Desambra',
  ];
  static const adidyMonth = 'Volana *';
  static const adidyMonthRequired = 'Tsy maintsy misafidy volana';
  static String adidyMonthRow(String month, double amount, String? unite) {
    if (amount <= 0) return '$month : —';
    final amt = amount.toStringAsFixed(0);
    return unite == null ? '$month : $amt' : '$month : $amt $unite';
  }
  static String adidyMonthsDone(int done, int total) => '$done / $total volana';

  // ---- Adidy : Fiangonana ----
  static const adidyForMpiandry = 'Mpiandry';
  static const adidyForFiangonana = 'Fiangonana';
  static const adidyFiangonanaTitle = "Adidin'ny Fiangonana";
  static const adidyFiangonanaSearchHint = "Anaran'ny Fiangonana";
  static const adidyFiangonanaSearchEmpty =
      "Soraty ny anarana hikarohana Fiangonana.";
  static const noFiangonanaFound =
      'Tsy misy Fiangonana mifanaraka amin\'izany, amin\'ity Sinoda ity.';
  static const noAdidyTypesFiangonana =
      "Mbola tsy misy karazana adidy voafaritra ho an'ny Fiangonana, amin'ity Toby ity.";
  static const noAdidyForFiangonana =
      "Mbola tsy misy karazana adidy voafaritra ho an'ny Fiangonana.";

  // ---- Financement ----
  static const financement = 'Vola';

  static const financementAmountPaid = 'Vola naloa *';
  static String entreeProgress(String paid, String target) =>
      '$paid / $target Ar';
  static String entreeTotalPaid(String paid) => '$paid Ar voaloa';
  static String monthYearLabel(String yyyyMm) {
    final p = yyyyMm.split('-');
    final m = int.tryParse(p.length == 2 ? p[1] : '');
    if (m == null || m < 1 || m > 12) return yyyyMm;
    return '${months[m - 1]} ${p[0]}';
  }

  static const maladeFinancement = 'Fandoavam-bola';
  static const entreeMonthOutOfRange =
      "Tsy tao anatin'ny fitoerany ny volana voafidy.";
  static const loyerLabel = 'Hofan-trano';
  static const droitLabel = 'Saram-pidirana';
  static const noFinancementConfig =
      "Tsy mandray hofan-trano na saram-pidirana amin'ny marary ity Toby ity.";

  static const financementConfigTitle = 'Hofan-trano sy saram-pidirana';
  static const loyerMensuelLabel = 'Hofan-trano isam-bolana (tsy voatery)';
  static const droitAdmissionLabel = 'Saram-pidirana (tsy voatery)';

  static const fidiranaTitle = 'Fidirana';
  static const newFidirana = 'Fidirana vaovao';
  static const noFidirana = 'Mbola tsy misy fidirana voasoratra.';
  static const fidiranaMontant = 'Vola *';
  static const fidiranaNom = 'Avy amin\'iza (tsy voatery)';
  static const fidiranaMotif = "Anton'ny fidirana (tsy voatery)";
  static String fidiranaAdidy(String type) => 'Adidy : $type';

  static const depenseTitle = 'Fandaniana';
  static const newDepense = 'Fandaniana vaovao';
  static const noDepenses = 'Mbola tsy misy fandaniana voasoratra.';
  static const depenseMontant = 'Vola *';
  static const depenseMotif = "Anton'ny fandaniana";
  static const depenseDate = 'Daty';
  static const financementMontantInvalid =
      'Tsy maintsy mihoatra ny aotra ny vola';
  static String loyerMontantTropEleve(String montantMensuel) =>
      "Mihoatra be loatra noho ny hofan-trano voafaritra ($montantMensuel Ar) ny vola nalefa.";

  static const financementBalance = 'Vola sisa';
  static const financementTotalRentrees = "Fitambaran'ny fidirana";
  static const financementTotalDepenses = "Fitambaran'ny fandaniana";
  static const financementPeriodYear = "Amin'ity taona ity";
  static const financementPeriodMonth = "Amin'ity volana ity";
}

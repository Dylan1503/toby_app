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
  static const cardNotValid = 'Tsy mbola manan-kery ity karatra ity';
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

  // ---- Marary ----
  static const newSick = 'Marary vaovao';
  static const filterPresent = 'Eto';
  static const filterExited = 'Nivoaka';
  static const filterAll = 'Rehetra';
  static const noSick = 'Tsy misy marary.';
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

  // ---- Mombamomba ny Toby (tantara, birao, ray aman-dreny) ----
  static const aboutToby = 'Mombamomba ny Toby';
  static const historyTitle = 'Tantara';
  static const bureauTitle = 'Birao';
  static const leadersTitle = 'Ray aman-dreny';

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
}

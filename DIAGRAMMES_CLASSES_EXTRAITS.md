# Diagrammes de classe extraits (pour lecture visuelle)

Simple extraction des trois diagrammes de classe du mémoire (5.6, 6.3, 6.4), sans aucun texte d'analyse — juste pour les voir les uns après les autres ou les coller dans un visualiseur Mermaid. Rien n'est modifié dans `MEMOIRE_CONTENU.md`. L'analyse de leurs rapports (qui contient quoi, pourquoi) est dans `ANALYSE_DIAGRAMMES_CLASSES.md`.

---

## 5.6 — Modélisation du domaine

```mermaid
classDiagram
    class Sinoda {
        numeroSinoda
        nomSinoda
    }
    class Toby {
        idToby
        nomToby
        numSinoda
    }
    class Mpiandry {
        idMpiandry
        numCarte
        nom
        prenom
        verrouiller
    }
    class Fiangonana {
        idFiangonana
        numSinoda
        nom
    }
    class Malade {
        idMalade
        uuid
        nom
        age
        sexe
        dateEntree
        dateSortie
    }
    class Formation {
        idFormation
        uuid
        titre
        dateDebut
        dateFin
    }
    class PresenceMpiandry {
        idPresence
        uuid
        dateEntree
        dateSortie
    }
    class PresenceFormation {
        idPresence
        uuid
        date
    }
    class BienPermanent {
        idBien
        uuid
        nom
        dateAcquisition
    }
    class BienNonPermanent {
        idBien
        uuid
        nom
        nomDonateur
        dateEntree
        dateSortie
    }
    class TypeAdidy {
        idTypeAdidy
        uuid
        nom
        unite
        periodicite
        cible
        cibleRepetee
        pour
        actif
    }
    class AdidyVersement {
        idVersement
        uuid
        montant
        date
        moisConcerne
    }
    class FinancementConfig {
        idConfig
        uuid
        montantLoyerMensuel
        montantDroitAdmission
    }
    class EntreeFinanciere {
        idEntree
        uuid
        moisConcerne
        nom
        motif
        montant
        date
    }
    class Depense {
        idDepense
        uuid
        motif
        montant
        date
    }
    class TobyTantara {
        idTantara
        uuid
        anarana
        niorenana
        mampiavaka
    }
    class Birao {
        idBirao
        uuid
        poste
        anarana
        contact
    }
    class DirigeantToby {
        idDirigeant
        uuid
        anarana
        dateDebut
        dateFin
    }
    class Synchronisation {
        idSync
        dateCreationLocale
        dateEnvoiServeur
        statut
        nombreTentatives
    }

    Sinoda "1" -- "*" Toby : regroupe
    Sinoda "1" -- "*" Mpiandry : rattache
    Sinoda "1" -- "*" Fiangonana : rattache
    Toby "1" *-- "*" Malade : accueille
    Toby "1" *-- "*" Formation : organise
    Toby "1" *-- "*" BienPermanent : possède
    Toby "1" *-- "*" BienNonPermanent : reçoit
    Toby "1" *-- "*" TypeAdidy : définit
    Toby "1" *-- "*" Depense : engage
    Toby "1" *-- "*" DirigeantToby : a pour dirigeants
    Toby "1" *-- "1" FinancementConfig : configure
    Toby "1" *-- "1" TobyTantara : a pour histoire
    Toby "1" *-- "7" Birao : a pour bureau
    Mpiandry "1" -- "*" PresenceMpiandry : effectue
    Mpiandry "1" -- "*" PresenceFormation : participe à
    Formation "1" *-- "*" PresenceFormation : enregistre
    TypeAdidy "1" *-- "*" AdidyVersement : reçoit
    Mpiandry "0..1" -- "*" AdidyVersement : verse
    Fiangonana "0..1" -- "*" AdidyVersement : verse
    Malade "0..1" -- "*" EntreeFinanciere : couvre
```

---

## 6.3 — Diagramme de classe de conception pour chaque cas d'utilisation

### Configurer le Toby

```mermaid
classDiagram
    class ReferenceSyncService {
        +fetchTobyList() List~TobyInfo~
        +selectToby(toby)
    }
    class TobyInfo {
        id
        nom
        numSinoda
        nomSinoda
    }
    class SettingsStore {
        +saveToby(id, numSinoda, nom)
    }
    class ApiClient {
        +getJson(path)
    }
    ReferenceSyncService ..> TobyInfo : retourne
    ReferenceSyncService o-- SettingsStore : enregistre via
    ReferenceSyncService o-- ApiClient : interroge
```

### Télécharger les données de référence

```mermaid
classDiagram
    class ReferenceSyncService {
        +downloadReference(onProgress)
    }
    class SettingsStore {
        +cursor(table) int
        +setCursor(table, value)
        +isTableDone(table) bool
        +setTableDone(table)
        +setLastRefreshAt(table, value)
        +setReferenceReady()
    }
    class ApiClient {
        +getJson(path, params)
    }
    class DatabaseHelper {
        +upsertMpiandry(rows)
        +upsertFiangonana(rows)
        +count(table) int
    }
    ReferenceSyncService o-- SettingsStore : suit la progression via
    ReferenceSyncService o-- ApiClient : télécharge via
    ReferenceSyncService o-- DatabaseHelper : enregistre via
```

### Rafraîchir les données de référence

```mermaid
classDiagram
    class ReferenceSyncService {
        +refreshReference(onProgress) RefreshResult
    }
    class RefreshResult {
        counts
        +total int
    }
    class SettingsStore {
        +lastRefreshAt(table) String
        +setLastRefreshAt(table, value)
    }
    class ApiClient {
        +getJson(path, params)
    }
    class DatabaseHelper {
        +upsertMpiandry(rows)
        +upsertFiangonana(rows)
    }
    ReferenceSyncService ..> RefreshResult : retourne
    ReferenceSyncService o-- SettingsStore : lit/avance le repère via
    ReferenceSyncService o-- ApiClient : télécharge via
    ReferenceSyncService o-- DatabaseHelper : met à jour via
```

### Scanner une présence Mpiandry

```mermaid
classDiagram
    class PresenceService {
        +lookup(numCarte) MpiandryScan
        +checkIn(scan)
        +checkOut(scan)
    }
    class MpiandryScan {
        mpiandry
        openPresence
        +id int
        +numCarte String
        +isPresent bool
        +fullName String
    }
    class DatabaseHelper {
        +findMpiandryByNumCarte(numCarte)
        +database
    }
    PresenceService ..> MpiandryScan : retourne
    PresenceService o-- DatabaseHelper : persiste via
```

### Consulter les présents / historique

```mermaid
classDiagram
    class PresenceService {
        +currentlyPresent() List~Map~
        +history() List~PresenceStay~
        +historyGroups() List~PresenceGroup~
    }
    class PresenceStay {
        fullName
        numCarte
        nomFiangonana
        entree
        sortie
        +isPresent bool
    }
    class PresenceGroup {
        entryDay
        exitDay
        members
        +isOngoing bool
    }
    class DatabaseHelper {
        +database
    }
    PresenceService ..> PresenceStay : retourne
    PresenceService ..> PresenceGroup : retourne
    PresenceGroup o-- PresenceStay : regroupe
    PresenceService o-- DatabaseHelper : lit via
```

### Gérer les formations

```mermaid
classDiagram
    class FormationService {
        +create(titre, debut, fin) Formation
        +find(id) Formation
        +canEdit(f) bool
        +update(...) Formation
        +list() List~Formation~
        +registerPresence(formation, numCarte) FormationPresence
        +undo(presenceId)
        +attendance(formation) List~Map~
    }
    class Formation {
        id
        titre
        dateDebut
        dateFin
        presenceCount
        +isOngoingOn(day) bool
    }
    class FormationPresence {
        id
        fullName
        nomFiangonana
        alreadyRecorded
    }
    class DatabaseHelper {
        +insertLocal(table, values)
        +findMpiandryByNumCarte(numCarte)
    }
    FormationService ..> Formation : crée / retourne
    FormationService ..> FormationPresence : retourne
    FormationService o-- DatabaseHelper : persiste via
```

### Gérer les malades

```mermaid
classDiagram
    class MaladeService {
        +create(...) Malade
        +update(...) Malade
        +find(id) Malade
        +list(present) List~Malade~
        +countPresent() int
        +recordSortie(malade, date)
    }
    class Malade {
        id
        nom
        age
        sexe
        dateEntree
        dateSortie
        +isPresent bool
    }
    class DatabaseHelper {
        +insertLocal(table, values)
    }
    MaladeService ..> Malade : crée / retourne
    MaladeService o-- DatabaseHelper : persiste via
```

### Gérer les biens

```mermaid
classDiagram
    class BienService {
        +createPermanent(...) Bien
        +createNonPermanent(...) Bien
        +updatePermanent(...) Bien
        +updateNonPermanent(...) Bien
        +find(permanent, id) Bien
        +list(permanent) List~Bien~
        +recordReprise(bien, date)
    }
    class Bien {
        id
        permanent
        nom
        nomDonateur
        date
        dateSortie
        +isRepris bool
    }
    class DatabaseHelper {
        +insertLocal(table, values)
    }
    BienService ..> Bien : crée / retourne
    BienService o-- DatabaseHelper : persiste via
```

### Gérer les Adidy

```mermaid
classDiagram
    class TypeAdidyService {
        +create(...) TypeAdidy
        +find(id) TypeAdidy
        +canEdit(id) bool
        +update(...) TypeAdidy
        +deactivate(id)
        +list(pourMpiandry, activeOnly) List~TypeAdidy~
    }
    class AdidyService {
        +progressForMpiandry(id, annee) List~AdidyProgress~
        +progressForFiangonana(id, annee) List~AdidyProgress~
        +recordVersementMpiandry(...)
        +recordVersementFiangonana(...)
    }
    class TypeAdidy {
        id
        nom
        unite
        periodicite
        cible
        cibleRepetee
        pour
        actif
    }
    class AdidyProgress {
        type
        total
        parMois
        atteint
    }
    class DatabaseHelper {
        +insertLocal(table, values)
        +searchFiangonana(query, numSinoda)
    }
    AdidyService o-- TypeAdidyService : s'appuie sur
    AdidyService ..> AdidyProgress : retourne
    AdidyProgress o-- TypeAdidy : concerne
    TypeAdidyService ..> TypeAdidy : crée / retourne
    AdidyService o-- DatabaseHelper : persiste via
    TypeAdidyService o-- DatabaseHelper : persiste via
```

### Gérer le Financement

```mermaid
classDiagram
    class FinancementConfigService {
        +get() FinancementConfig
        +save(...) FinancementConfig
    }
    class EntreeFinanciereService {
        +progressForMalade(malade) MaladeFinancementInfo
        +recordLoyer(...)
        +recordDroitAdmission(...)
        +recordFidirana(...)
    }
    class FinancementSummaryService {
        +summary(period) FinancementSummary
    }
    class FinancementConfig {
        montantLoyerMensuel
        montantDroitAdmission
    }
    class MaladeFinancementInfo {
        loyer
        droit
    }
    class FinancementSummary {
        totalRentrees
        totalDepenses
        solde
    }
    class DatabaseHelper
    EntreeFinanciereService o-- FinancementConfigService : consulte
    EntreeFinanciereService ..> MaladeFinancementInfo : retourne
    FinancementConfigService ..> FinancementConfig : retourne
    FinancementSummaryService ..> FinancementSummary : retourne
    EntreeFinanciereService o-- DatabaseHelper : persiste via
    FinancementSummaryService o-- DatabaseHelper : lit via
```

### Gérer l'identité du Toby

```mermaid
classDiagram
    class TantaraService {
        +get() Tantara
        +save(...) Tantara
    }
    class Tantara {
        niorenana
        anarana
        teninAndriamanitra
        isanKeritaona
        mampiavaka
    }
    class BiraoService {
        +list() List~MembreBirao~
        +update(poste, ...)
    }
    class MembreBirao {
        id
        poste
        anarana
        contact
        +estVide bool
    }
    class DirigeantService {
        +list() List~DirigeantToby~
        +find(id) DirigeantToby
        +create(...) DirigeantToby
        +cloturer(dirigeant, dateFin)
    }
    class DirigeantToby {
        id
        anarana
        dateDebut
        dateFin
        +enCours bool
    }
    class DatabaseHelper
    TantaraService ..> Tantara : retourne
    TantaraService o-- DatabaseHelper : persiste via
    BiraoService ..> MembreBirao : retourne
    BiraoService o-- DatabaseHelper : persiste via
    DirigeantService ..> DirigeantToby : crée / retourne
    DirigeantService o-- DatabaseHelper : persiste via
```

### Synchroniser (Alefa)

```mermaid
classDiagram
    class SyncService {
        +countPending() int
        +push() int
        +history() List~Map~
    }
    class ApiClient {
        +postJson(path, body)
    }
    class DatabaseHelper {
        +unsynced(table)
        +markSynced(table, uuids)
    }
    class SettingsStore {
        +idToby int
    }
    SyncService o-- ApiClient : envoie via
    SyncService o-- DatabaseHelper : lit/marque via
    SyncService o-- SettingsStore : identifie le Toby via
```

### Restaurer les données

```mermaid
classDiagram
    class RestoreService {
        +restore() int
    }
    class ApiClient {
        +getJson(path)
    }
    class DatabaseHelper {
        +database
    }
    class SettingsStore {
        +idToby int
    }
    RestoreService o-- ApiClient : télécharge via
    RestoreService o-- DatabaseHelper : réconcilie via
    RestoreService o-- SettingsStore : identifie le Toby via
```

---

## 6.4 — Diagramme de classe de conception globale

```mermaid
classDiagram
    class SettingsStore {
        +saveToby(idToby, numSinoda)
        +setReferenceReady()
        +setCursor(table, value)
        +setLastRefreshAt(table, value)
    }
    class ApiClient {
        +getJson(path)
        +postJson(path, body)
    }
    class DatabaseHelper {
        +database
        +upsertMpiandry(rows)
        +upsertFiangonana(rows)
        +findMpiandryByNumCarte(numCarte)
        +searchFiangonana(query, numSinoda)
        +insertLocal(table, values)
        +unsynced(table)
        +markSynced(table, uuids)
        +markDirty(table, uuid)
    }

    class ReferenceSyncService {
        +selectToby(toby)
        +downloadReference(onProgress)
        +refreshReference()
    }
    class PresenceService {
        +lookup(numCarte) MpiandryScan
        +checkIn(scan)
        +checkOut(scan)
        +currentlyPresent()
        +historyGroups()
    }
    class FormationService {
        +create(...) Formation
        +find(id) Formation
        +update(...) Formation
        +canEdit(formation) bool
        +registerPresence(formation, numCarte)
        +undo(presenceId)
    }
    class MaladeService {
        +create(...) Malade
        +update(...) Malade
        +find(id) Malade
        +countPresent() int
        +recordSortie(malade, date)
    }
    class BienService {
        +createPermanent(...) Bien
        +createNonPermanent(...) Bien
        +updatePermanent(...) Bien
        +updateNonPermanent(...) Bien
        +find(permanent, id) Bien
        +recordReprise(bien, date)
    }
    class TypeAdidyService {
        +create(...) TypeAdidy
        +find(id) TypeAdidy
        +canEdit(id) bool
        +update(...) TypeAdidy
        +deactivate(id)
        +list(pourMpiandry, activeOnly)
    }
    class AdidyService {
        +progressForMpiandry(id, annee)
        +progressForFiangonana(id, annee)
        +recordVersementMpiandry(...)
        +recordVersementFiangonana(...)
    }
    class FinancementConfigService {
        +get() FinancementConfig
        +save(...) FinancementConfig
    }
    class EntreeFinanciereService {
        +progressForMalade(malade)
        +recordLoyer(...)
        +recordDroitAdmission(...)
        +recordFidirana(...)
    }
    class DepenseService {
        +create(...) Depense
        +list() List~Depense~
    }
    class FinancementSummaryService {
        +summary(period) FinancementSummary
    }
    class TantaraService {
        +get() Tantara
        +save(...) Tantara
    }
    class BiraoService {
        +list() List~MembreBirao~
        +update(poste, ...)
    }
    class DirigeantService {
        +list() List~DirigeantToby~
        +create(...) DirigeantToby
        +cloturer(dirigeant, dateFin)
    }
    class SyncService {
        +countPending() int
        +push() int
        +history()
    }
    class RestoreService {
        +restore() int
    }

    ReferenceSyncService o-- ApiClient : télécharge via
    ReferenceSyncService o-- DatabaseHelper : enregistre via
    ReferenceSyncService o-- SettingsStore : suit l'état via
    PresenceService o-- DatabaseHelper : persiste via
    FormationService o-- DatabaseHelper : persiste via
    MaladeService o-- DatabaseHelper : persiste via
    BienService o-- DatabaseHelper : persiste via
    TypeAdidyService o-- DatabaseHelper : persiste via
    AdidyService o-- TypeAdidyService : s'appuie sur
    AdidyService o-- DatabaseHelper : persiste via
    FinancementConfigService o-- DatabaseHelper : persiste via
    EntreeFinanciereService o-- FinancementConfigService : consulte
    EntreeFinanciereService o-- DatabaseHelper : persiste via
    DepenseService o-- DatabaseHelper : persiste via
    FinancementSummaryService o-- DatabaseHelper : lit via
    TantaraService o-- DatabaseHelper : persiste via
    BiraoService o-- DatabaseHelper : persiste via
    DirigeantService o-- DatabaseHelper : persiste via
    SyncService o-- ApiClient : envoie via
    SyncService o-- DatabaseHelper : lit/marque via
    SyncService o-- SettingsStore : identifie le Toby via
    RestoreService o-- ApiClient : télécharge via
    RestoreService o-- DatabaseHelper : réconcilie via
    RestoreService o-- SettingsStore : identifie le Toby via
```

<!-- À copier dans : resources/views/toby/toby-mobile-malade.blade.php -->
<x-layout-base :titre="$malade->nom">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-bed-pulse"></span> {{ $malade->nom }} — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Mêmes champs, mêmes libellés et même mapping Lahy/Vavy/Tsy
         manambady... que l'app (MaladeDetailScreen, Mg.storedValue) —
         demandé en direct le 2026-10-27 pour une fiche identique des deux
         côtés. Lecture seule : pas de bouton "enregistrer sortie" ici. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $isPresent = $malade->date_sortie === null;
        $entreeDisplay = \Carbon\Carbon::parse($malade->date_entree)->format('d/m/Y');
        $sortieDisplay = $malade->date_sortie !== null
            ? \Carbon\Carbon::parse($malade->date_sortie)->format('d/m/Y')
            : null;
        $infoRows = [
            ['label' => 'Tonga ny', 'value' => $entreeDisplay],
            ['label' => 'Taona', 'value' => $malade->age],
            ['label' => 'Lahy na vavy', 'value' => \App\Http\Controllers\MobileDataController::storedValueLabel($malade->sexe)],
            ['label' => 'Adiresy', 'value' => $malade->adresse],
            ['label' => 'Fiainam-pianakaviana', 'value' => \App\Http\Controllers\MobileDataController::storedValueLabel($malade->situation_familiale)],
            ['label' => "Isan'ny zanaka", 'value' => $malade->nombre_enfants],
            ['label' => 'Asa', 'value' => $malade->profession],
            ['label' => 'Fiangonana niaviana', 'value' => $malade->nom_fiangonana],
            ['label' => "Mpandray (mandray fanasan'ny Tompo)", 'value' => $malade->mpandray ? 'Eny' : 'Tsia'],
            ['label' => 'Efa nanaovana asa', 'value' => $malade->efa_nanaovana_asa ? 'Eny' : 'Tsia'],
            ['label' => 'Dinika fandraisana', 'value' => $malade->dinika_fandraisana],
        ];
    @endphp

    <div class="{{ $card }}">
        <div style="font-size:16px; font-weight:700; {{ $isPresent ? 'color:#2563eb;' : 'color:#374151;' }}">
            {{ $isPresent ? 'Mbola eto' : 'Nivoaka ny ' . $sortieDisplay }}
        </div>
    </div>

    <div class="{{ $card }}">
        @foreach($infoRows as $r)
            <div style="display:flex; justify-content:space-between; align-items:baseline; gap:12px; padding:5px 0; font-size:14px; {{ !$loop->last ? 'border-bottom:1px solid #f3f4f6;' : '' }}">
                <span style="color:#6b7280;">{{ $r['label'] }}</span>
                <span style="text-align:right; font-weight:500;">{{ $r['value'] ?? '—' }}</span>
            </div>
        @endforeach
    </div>

</x-layout-base>

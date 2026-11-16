<!-- À copier dans : resources/views/toby/toby-mobile-birao.blade.php -->
<x-layout-base :titre="\App\Http\Controllers\MobileDataController::biraoPosteLabel($poste)">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-users"></span> {{ \App\Http\Controllers\MobileDataController::biraoPosteLabel($poste) }} — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Mêmes champs que le formulaire du Birao côté app
         (BiraoFormScreen) — demandé en direct le 2026-10-28. Lecture seule :
         pas de modification ici. Un poste peut n'avoir encore aucune ligne
         reçue (jamais "créé"/"supprimé", juste rempli ou non) : affiché
         "Mbola tsy voafenoina." comme BiraoScreen côté app. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $empty = 'text-xs text-gray-500 italic';
    @endphp

    <div class="{{ $card }}">
        @if($membre === null)
            <div class="{{ $empty }}">Mbola tsy voafenoina.</div>
        @else
            @php
                $infoRows = [
                    ['label' => 'Anarana', 'value' => $membre->anarana],
                    ['label' => 'Fitandremana', 'value' => $membre->fitandremana],
                    ['label' => 'Fifandraisana', 'value' => $membre->contact],
                    ['label' => 'Mpitandrina', 'value' => $membre->mpitandrina ? 'Eny' : 'Tsia'],
                    ['label' => 'Mpiandry', 'value' => $membre->mpiandry ? 'Eny' : 'Tsia'],
                ];
            @endphp
            @foreach($infoRows as $r)
                <div style="display:flex; justify-content:space-between; align-items:baseline; gap:12px; padding:5px 0; font-size:14px; {{ !$loop->last ? 'border-bottom:1px solid #f3f4f6;' : '' }}">
                    <span style="color:#6b7280;">{{ $r['label'] }}</span>
                    <span style="text-align:right; font-weight:500;">{{ $r['value'] ?? '—' }}</span>
                </div>
            @endforeach
        @endif
    </div>

</x-layout-base>

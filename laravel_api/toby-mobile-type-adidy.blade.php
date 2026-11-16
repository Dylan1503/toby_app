<!-- À copier dans : resources/views/toby/toby-mobile-type-adidy.blade.php -->
<x-layout-base :titre="$type->nom">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-hand-holding-heart"></span> {{ $type->nom }} — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Mêmes champs et même logique conditionnelle que l'app
         (AdidyTypeDetailScreen) — Singa affiché seulement si renseigné, "Vola
         (Ariary)" seulement si est_argent (RG25, resté invisible sur le web
         jusqu'ici). Mbola mihatra ajouté en plus (pas dans l'app, qui montre
         l'état actif/inactif via la présence du bouton "Esory", absent ici
         en lecture seule). Demandé en direct le 2026-10-28. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $cibleLabel = $type->cible_repetee ? 'Tanjona isam-bolana' : 'Tanjona isan-taona';
        $cibleValue = number_format((float) $type->cible, 0, ',', ' ')
            . ($type->unite !== null ? ' ' . $type->unite : '');
        $infoRows = [
            ["Ho an'ny", $type->pour === 'mpiandry' ? 'Mpiandry' : 'Fiangonana'],
            ['Matetika', \App\Http\Controllers\MobileDataController::periodiciteLabel($type->periodicite)],
            [$cibleLabel, $cibleValue],
        ];
        if ($type->unite !== null) {
            $infoRows[] = ['Singa (Ar, kg...)', $type->unite];
        }
        $infoRows[] = ['Mbola mihatra', $type->actif ? 'Eny' : 'Tsia'];
        if ($type->est_argent) {
            $infoRows[] = ['Vola (Ariary)', 'Eny'];
        }
    @endphp

    <div class="{{ $card }}">
        @foreach($infoRows as [$label, $value])
            <div style="display:flex; justify-content:space-between; align-items:baseline; gap:12px; padding:5px 0; font-size:14px; {{ !$loop->last ? 'border-bottom:1px solid #f3f4f6;' : '' }}">
                <span style="color:#6b7280;">{{ $label }}</span>
                <span style="text-align:right; font-weight:500;">{{ $value ?? '—' }}</span>
            </div>
        @endforeach
    </div>

</x-layout-base>

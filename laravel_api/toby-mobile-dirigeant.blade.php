<!-- À copier dans : resources/views/toby/toby-mobile-dirigeant.blade.php -->
<x-layout-base :titre="$dirigeant->anarana">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-user-tie"></span> {{ $dirigeant->anarana }} — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Mêmes champs et mêmes libellés que l'app (DirigeantDetailScreen) —
         demandé en direct le 2026-10-28. Lecture seule : pas de bouton
         "clôturer le mandat" ici. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $enCours = $dirigeant->date_fin === null;
        $debutDisplay = \Carbon\Carbon::parse($dirigeant->date_debut)->format('d/m/Y');
        $finDisplay = $dirigeant->date_fin !== null
            ? \Carbon\Carbon::parse($dirigeant->date_fin)->format('d/m/Y')
            : null;
        $infoRows = [
            ['label' => 'Daty nanombohana *', 'value' => $debutDisplay],
            ['label' => 'Fitandremana', 'value' => $dirigeant->fitandremana],
            ['label' => 'Fifandraisana', 'value' => $dirigeant->contact],
            ['label' => 'Mpitandrina', 'value' => $dirigeant->mpitandrina ? 'Eny' : 'Tsia'],
            ['label' => 'Mpiandry', 'value' => $dirigeant->mpiandry ? 'Eny' : 'Tsia'],
        ];
    @endphp

    <div class="{{ $card }}">
        <div style="font-size:16px; font-weight:700; {{ $enCours ? 'color:#2563eb;' : 'color:#374151;' }}">
            {{ $enCours ? 'Mbola eo amin\'ny raharaha' : "$debutDisplay - $finDisplay" }}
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

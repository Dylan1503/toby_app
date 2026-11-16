<!-- À copier dans : resources/views/toby/toby-mobile-tantara.blade.php -->
<x-layout-base :titre="'Tantara'">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-book"></span> Tantara — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Mêmes champs que TantaraScreen côté app, simplement déplacés sur
         leur propre page (auparavant tout affiché d'entrée sur la page
         principale, ce qui la surchargeait) — demandé en direct le
         2026-10-28. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $empty = 'text-xs text-gray-500 italic';
    @endphp

    <div class="{{ $card }}">
        @if($tantara)
            <x-card-borderLeft>
                <x-listing-show :label="'Niorenana'" :value="$tantara->niorenana ?? '—'"></x-listing-show>
            </x-card-borderLeft>
            <x-card-borderLeft>
                <x-listing-show :label="'Anarana'" :value="$tantara->anarana ?? '—'"></x-listing-show>
            </x-card-borderLeft>
            <x-card-borderLeft>
                <x-listing-show :label="'Tenin\'Andriamanitra'" :value="$tantara->tenin_andriamanitra ?? '—'"></x-listing-show>
            </x-card-borderLeft>
            <x-card-borderLeft>
                <x-listing-show :label="'Isan-keritaona'" :value="$tantara->isan_keritaona ?? '—'"></x-listing-show>
            </x-card-borderLeft>
            <x-card-borderLeft>
                <x-listing-show :label="'Mampiavaka'" :value="$tantara->mampiavaka ?? '—'"></x-listing-show>
            </x-card-borderLeft>
        @else
            <div class="{{ $empty }}">Mbola tsy nalefa.</div>
        @endif
    </div>

</x-layout-base>

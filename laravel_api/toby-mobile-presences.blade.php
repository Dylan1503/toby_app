<!-- À copier dans : resources/views/toby/toby-mobile-presences.blade.php -->
<x-layout-base :titre="'Fahatongavan\'ny Mpiandry'">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-user-check"></span> Fahatongavan'ny Mpiandry — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Mêmes classes Tailwind que toby-mobile.blade.php (déjà compilées sur
         ce site) : voir la remarque sur le CSS pré-compilé/purgé là-bas. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $empty = 'text-xs text-gray-500 italic';
    @endphp

    {{-- Regroupé par séjour (même jour d'arrivée et de départ, heure de
         Madagascar) — exactement comme l'app (PresenceService.groupStays,
         lib/screens/presents_screen.dart). Résumé seulement ici (date +
         nombre de mpiandry) : la liste des membres vit sur sa propre page
         (presencesMpiandryGroupDetail), comme PresenceGroupDetailScreen
         côté app — demandé en direct le 2026-10-28 pour ne pas tout
         déplier d'entrée. --}}
    @if(count($groups) === 0)
        <div class="{{ $card }}">
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        </div>
    @else
        @foreach($groups as $g)
            <a href="{{ $g['link'] }}"
               class="{{ $card }}" style="display:block; text-decoration:none; color:inherit;">
                <div style="display:flex; align-items:center; justify-content:space-between; gap:8px;">
                    <div style="font-size:17px; font-weight:700; {{ $g['ongoing'] ? 'color:#2563eb;' : 'color:#374151;' }}">
                        {{ $g['title'] }}
                    </div>
                    <span style="color:#6b7280; font-size:13px; white-space:nowrap;">{{ count($g['members']) }} mpiandry</span>
                </div>
            </a>
        @endforeach
    @endif

</x-layout-base>

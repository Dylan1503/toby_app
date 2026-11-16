<!-- À copier dans : resources/views/toby/toby-mobile-versements-payers.blade.php -->
<x-layout-base :titre="'Fandoavana Adidy'">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-coins"></span> Fandoavana Adidy — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Un payeur par ligne (Mpiandry ou Fiangonana), pas un versement par
         ligne : évite que cette liste grossisse sans fin à mesure que les
         gens paient au fil des années (voir MobileDataController::
         versementsAdidyGrouped). Clic → l'historique complet de cette
         personne. Demandé en direct le 2026-10-28. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $empty = 'text-xs text-gray-500 italic';
    @endphp

    <div class="{{ $card }}">
        @if(count($payers) === 0)
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div style="display:flex; flex-direction:column; gap:8px;">
                @foreach($payers as $p)
                    <a href="{{ route('toby.mobile.versements.payer', ['id' => $id, 'type' => $p['type'], 'payerId' => $p['payerId']]) }}"
                       style="display:block; text-decoration:none; color:inherit; border:1px solid #e5e7eb; border-radius:8px; padding:10px 12px;">
                        <div style="font-weight:600; font-size:15px;">{{ $p['nom'] }}</div>
                        <div style="color:#6b7280; font-size:13px; margin-top:2px;">
                            {{ $p['count'] }} fandoavana
                        </div>
                    </a>
                @endforeach
            </div>
        @endif
    </div>

</x-layout-base>

<!-- À copier dans : resources/views/toby/toby-mobile-presences-group.blade.php -->
<x-layout-base :titre="$group['title']">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas fa-user-check"></span> {{ $group['title'] }} — {{ $toby->NomToby }}
        </h3>
        <a href="{{ $backUrl }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    {{-- Les membres d'un séjour précis (voir
         MobileDataController::presencesMpiandryGroupDetail) — même contenu
         qu'avant sur toby-mobile-presences.blade.php, juste déplacé sur sa
         propre page, comme PresenceGroupDetailScreen côté app. Demandé en
         direct le 2026-10-28. Nom cliquable vers la fiche Mpiandry du site
         (mpiandry.show), déjà utilisée par le système de présence existant
         — demandé le même jour. --}}
    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
    @endphp

    <div class="{{ $card }}">
        @foreach($group['members'] as $m)
            <div style="padding:6px 0; {{ !$loop->last ? 'border-bottom:1px solid #f3f4f6;' : '' }}">
                <div style="margin-bottom:4px;">
                    <a href="{{ $m->link }}" style="text-decoration:none; display:inline-block;">
                        <x-secondary-button>{{ $m->fullName }}</x-secondary-button>
                    </a>
                </div>
                <div style="color:#6b7280; font-size:13px;">{{ $m->detail }}</div>
            </div>
        @endforeach
    </div>

</x-layout-base>

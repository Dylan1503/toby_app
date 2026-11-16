<!-- Fichier complet, à utiliser pour REMPLACER entièrement resources/views/toby/toby-show.blade.php existant.
     Seul changement par rapport à l'original : un bouton "Application mobile" ajouté dans le footer,
     entre "Modifier" et "Retour". Comme cette vue ne reçoit pas de variable $id (seulement $toby et
     $route), le lien encode lui-même $toby->IDS_Toby en base64, comme le fait déjà TobyController::listingData(). -->
<x-layout-base :titre="'Toby'">
        <x-card-show
            :titre="$toby->NomToby"
        >
        <x-slot name="image">
            <span class="fas fa-people-roof text-gray-500 text-3xl"></span>
        </x-slot>

            <!-- Laharana SP Misy ny Toby -->
            <x-card-borderLeft>
                <x-listing-show
                    :label="'Synodamparitany'"
                    :value="$toby->Num_Sinoda"
                ></x-listing-show>
            </x-card-borderLeft>

            <!-- Anaran'ny Toby -->
            <x-card-borderLeft>
            <x-listing-show
                    :label="'Toby'"
                    :value="$toby->NomToby"
                    :icon="'fas fa-people-roof'"
                ></x-listing-show>
            </x-card-borderLeft>

            <!-- RAD Toby -->
            <x-card-borderLeft>
            <x-listing-show
                    :label="'RAD Toby'"
                    :value="$toby->PresidentToby"
                    :icon="'fas fa-user'"
                ></x-listing-show>
            </x-card-borderLeft>

            <!-- Telephone RAD Toby -->
            <x-card-borderLeft>
            <x-listing-show
                    :label="'Contact RAD Toby'"
                    :value="$toby->ContactToby"
                    :icon="'fas fa-phone'"
                ></x-listing-show>
            </x-card-borderLeft>

            <x-slot name="footer">
            {{-- flex-wrap + gap (pas space-x) : avec 3 boutons dont
                 "Application mobile", space-x-5 sans retour à la ligne
                 débordait sur petit écran ("Retour" coupé en "Retou",
                 constaté en direct le 2026-10-28). flex-wrap/gap-3 sont
                 déjà utilisés ailleurs sur le site (toby-mobile.blade.php),
                 donc déjà dans le CSS compilé. --}}
            <div class="mt-6 flex flex-wrap items-center gap-3">
                <a href="{{$route}}">
                    <x-secondary-button>
                    <span class="fas fa-edit mr-2"></span>
                    {{__('Modifier')}}
                    </x-secondary-button>
                </a>
                <a href="{{ route('toby.mobile', ['id' => base64_encode($toby->IDS_Toby)]) }}">
                    <x-secondary-button>
                    <span class="fas fa-mobile-screen mr-2"></span>
                    {{__('Application mobile')}}
                    </x-secondary-button>
                </a>
                <a href="{{route('toby')}}">
                    <x-secondary-button>
                    <span class="fas fa-arrow-left mr-2"></span>
                    {{__('Retour')}}
                    </x-secondary-button>
                </a>
            </div>
            </x-slot>

            </x-card-show>
</x-layout-base>

<!-- À copier dans : resources/views/toby/toby-mobile.blade.php -->
<x-layout-base :titre="'Toby'">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            {{ $toby->NomToby }} — Angon-drakitra avy amin'ny application mobile
        </h3>
        <a href="{{ route('toby.show', ['id' => $id]) }}">
            <x-secondary-button>
                <span class="fas fa-arrow-left mr-2"></span>
                {{ __('Retour') }}
            </x-secondary-button>
        </a>
    </div>

    @php
        $card = 'bg-white rounded border shadow p-5 space-y-3';
        $sectionTitle = 'font-bold text-gray-700 flex items-center gap-2';
        $badge = 'inline-flex items-center justify-center rounded-full bg-gray-500 text-white text-xs font-semibold w-6 h-6';
        $thead = 'text-left text-xs text-gray-500 border-b';
        $th = 'py-2 pr-4 font-semibold';
        $td = 'py-2 pr-4 align-top';
        $empty = 'text-xs text-gray-500 italic';
    @endphp

    {{-- Identité du Toby : Tantara --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-book"></span> Tantara</div>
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

    {{-- Birao --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-users"></span> Birao <span class="{{ $badge }}">{{ $birao->count() }}</span></div>
        @if($birao->isEmpty())
            <div class="{{ $empty }}">Mbola tsy nalefa.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Poste</th>
                            <th class="{{ $th }}">Anarana</th>
                            <th class="{{ $th }}">Fiangonana</th>
                            <th class="{{ $th }}">Kaonty</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($birao as $b)
                            <tr>
                                <td class="{{ $td }}">{{ \App\Http\Controllers\MobileDataController::biraoPosteLabel($b->poste) }}</td>
                                <td class="{{ $td }}">{{ $b->anarana ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $b->fitandremana ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $b->contact ?? '—' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        @endif
    </div>

    {{-- Dirigeants (Ray aman-dreny) --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-user-tie"></span> Ray aman-dreny <span class="{{ $badge }}">{{ $dirigeants->total() }}</span></div>
        @if($dirigeants->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Anarana</th>
                            <th class="{{ $th }}">Fiangonana</th>
                            <th class="{{ $th }}">Nanomboka</th>
                            <th class="{{ $th }}">Niafara</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($dirigeants as $d)
                            <tr>
                                <td class="{{ $td }}">{{ $d->anarana }}</td>
                                <td class="{{ $td }}">{{ $d->fitandremana ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $d->date_debut }}</td>
                                <td class="{{ $td }}">{{ $d->date_fin ?? 'Mbola eo' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $dirigeants->links() }}
        @endif
    </div>

    {{-- Malades --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-bed-pulse"></span> Marary <span class="{{ $badge }}">{{ $malades->total() }}</span></div>
        @if($malades->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Anarana</th>
                            <th class="{{ $th }}">Taona</th>
                            <th class="{{ $th }}">Sexe</th>
                            <th class="{{ $th }}">Fiangonana</th>
                            <th class="{{ $th }}">Niditra</th>
                            <th class="{{ $th }}">Nivoaka</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($malades as $m)
                            <tr>
                                <td class="{{ $td }}">{{ $m->nom }}</td>
                                <td class="{{ $td }}">{{ $m->age ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $m->sexe ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $m->nom_fiangonana ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $m->date_entree }}</td>
                                <td class="{{ $td }}">{{ $m->date_sortie ?? 'Mbola eo' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $malades->links() }}
        @endif
    </div>

    {{-- Présences Mpiandry --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-user-check"></span> Fahatongavan'ny Mpiandry <span class="{{ $badge }}">{{ $presencesMpiandry->total() }}</span></div>
        @if($presencesMpiandry->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Mpiandry</th>
                            <th class="{{ $th }}">Num. karatra</th>
                            <th class="{{ $th }}">Niditra</th>
                            <th class="{{ $th }}">Nivoaka</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($presencesMpiandry as $p)
                            <tr>
                                <td class="{{ $td }}">{{ $p->mpiandry_nom }} {{ $p->mpiandry_prenom }}</td>
                                <td class="{{ $td }}">{{ $p->mpiandry_num_carte }}</td>
                                <td class="{{ $td }}">{{ $p->date_entree_mg }}</td>
                                <td class="{{ $td }}">{{ $p->date_sortie_mg ?? 'Mbola eo' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $presencesMpiandry->links() }}
        @endif
    </div>

    {{-- Formations --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-chalkboard"></span> Fiofanana <span class="{{ $badge }}">{{ $formations->total() }}</span></div>
        @if($formations->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Lohateny</th>
                            <th class="{{ $th }}">Nanomboka</th>
                            <th class="{{ $th }}">Niafara</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($formations as $f)
                            <tr>
                                <td class="{{ $td }}">{{ $f->titre }}</td>
                                <td class="{{ $td }}">{{ $f->date_debut }}</td>
                                <td class="{{ $td }}">{{ $f->date_fin }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $formations->links() }}
        @endif
    </div>

    {{-- Présences aux formations --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-clipboard-check"></span> Fahatongavana amin'ny Fiofanana <span class="{{ $badge }}">{{ $presencesFormation->total() }}</span></div>
        @if($presencesFormation->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Fiofanana</th>
                            <th class="{{ $th }}">Mpiandry</th>
                            <th class="{{ $th }}">Daty</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($presencesFormation as $p)
                            <tr>
                                <td class="{{ $td }}">{{ $p->formation_titre }}</td>
                                <td class="{{ $td }}">{{ $p->mpiandry_nom }} {{ $p->mpiandry_prenom }}</td>
                                <td class="{{ $td }}">{{ $p->date }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $presencesFormation->links() }}
        @endif
    </div>

    {{-- Biens permanents --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-box"></span> Fananana maharitra <span class="{{ $badge }}">{{ $biensPermanents->total() }}</span></div>
        @if($biensPermanents->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Anarana</th>
                            <th class="{{ $th }}">Famaritana</th>
                            <th class="{{ $th }}">Nahazoana azy</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($biensPermanents as $b)
                            <tr>
                                <td class="{{ $td }}">{{ $b->nom }}</td>
                                <td class="{{ $td }}">{{ $b->description ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $b->date_acquisition ?? '—' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $biensPermanents->links() }}
        @endif
    </div>

    {{-- Biens non permanents (dons) --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-gift"></span> Fanomezana <span class="{{ $badge }}">{{ $biensNonPermanents->total() }}</span></div>
        @if($biensNonPermanents->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Anarana</th>
                            <th class="{{ $th }}">Mpanome</th>
                            <th class="{{ $th }}">Niditra</th>
                            <th class="{{ $th }}">Nalaina</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($biensNonPermanents as $b)
                            <tr>
                                <td class="{{ $td }}">{{ $b->nom }}</td>
                                <td class="{{ $td }}">{{ $b->nom_donateur ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $b->date_entree }}</td>
                                <td class="{{ $td }}">{{ $b->date_sortie ?? 'Tsy mbola nalaina' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $biensNonPermanents->links() }}
        @endif
    </div>

    {{-- Types d'Adidy --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-hand-holding-heart"></span> Karazana Adidy <span class="{{ $badge }}">{{ $typesAdidy->total() }}</span></div>
        @if($typesAdidy->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Anarana</th>
                            <th class="{{ $th }}">Ho an'ny</th>
                            <th class="{{ $th }}">Singa</th>
                            <th class="{{ $th }}">Matetika</th>
                            <th class="{{ $th }}">Tanjona</th>
                            <th class="{{ $th }}">Miverina isam-bolana</th>
                            <th class="{{ $th }}">Mbola mihatra</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($typesAdidy as $t)
                            <tr>
                                <td class="{{ $td }}">{{ $t->nom }}</td>
                                <td class="{{ $td }}">{{ $t->pour === 'mpiandry' ? 'Mpiandry' : 'Fiangonana' }}</td>
                                <td class="{{ $td }}">{{ $t->unite ?? '—' }}</td>
                                <td class="{{ $td }}">{{ \App\Http\Controllers\MobileDataController::periodiciteLabel($t->periodicite) }}</td>
                                <td class="{{ $td }}">{{ number_format((float) $t->cible, 0, ',', ' ') }}</td>
                                <td class="{{ $td }}">{{ $t->cible_repetee ? 'Eny' : 'Tsia' }}</td>
                                <td class="{{ $td }}">{{ $t->actif ? 'Eny' : 'Tsia' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $typesAdidy->links() }}
        @endif
    </div>

    {{-- Versements d'Adidy --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-coins"></span> Fandoavana Adidy <span class="{{ $badge }}">{{ $versementsAdidy->total() }}</span></div>
        @if($versementsAdidy->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Karazana</th>
                            <th class="{{ $th }}">Mpandoa</th>
                            <th class="{{ $th }}">Vola / isa</th>
                            <th class="{{ $th }}">Daty</th>
                            <th class="{{ $th }}">Volana voakasik'io</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($versementsAdidy as $v)
                            <tr>
                                <td class="{{ $td }}">{{ $v->type_nom }}</td>
                                <td class="{{ $td }}">
                                    {{ $v->mpiandry_nom ? $v->mpiandry_nom . ' ' . $v->mpiandry_prenom : $v->fiangonana_nom }}
                                </td>
                                <td class="{{ $td }}">{{ number_format((float) $v->montant, 0, ',', ' ') }} {{ $v->type_unite }}</td>
                                <td class="{{ $td }}">{{ $v->date }}</td>
                                <td class="{{ $td }}">{{ $v->mois_concerne ?? '—' }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $versementsAdidy->links() }}
        @endif
    </div>

    {{-- Configuration du Financement --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-sliders"></span> Fandrindrana ny Famatsiam-bola</div>
        @if($financementConfig)
            <x-card-borderLeft>
                <x-listing-show :label="'Hofan-trano isam-bolana'" :value="$financementConfig->montant_loyer_mensuel !== null ? number_format((float) $financementConfig->montant_loyer_mensuel, 0, ',', ' ') : 'Tsy mametra'"></x-listing-show>
            </x-card-borderLeft>
            <x-card-borderLeft>
                <x-listing-show :label="'Saram-pidirana'" :value="$financementConfig->montant_droit_admission !== null ? number_format((float) $financementConfig->montant_droit_admission, 0, ',', ' ') : 'Tsy mametra'"></x-listing-show>
            </x-card-borderLeft>
        @else
            <div class="{{ $empty }}">Mbola tsy nalefa.</div>
        @endif
    </div>

    {{-- Dépenses --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-money-bill-wave"></span> Vola nivoaka <span class="{{ $badge }}">{{ $depenses->total() }}</span></div>
        @if($depenses->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Anton'ny</th>
                            <th class="{{ $th }}">Vola</th>
                            <th class="{{ $th }}">Daty</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($depenses as $d)
                            <tr>
                                <td class="{{ $td }}">{{ $d->motif ?? '—' }}</td>
                                <td class="{{ $td }}">{{ number_format((float) $d->montant, 0, ',', ' ') }}</td>
                                <td class="{{ $td }}">{{ $d->date }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $depenses->links() }}
        @endif
    </div>

    {{-- Entrées financières --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-money-bill-trend-up"></span> Vola niditra <span class="{{ $badge }}">{{ $entreesFinancieres->total() }}</span></div>
        @if($entreesFinancieres->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div class="overflow-x-auto">
                <table class="w-full text-sm">
                    <thead class="{{ $thead }}">
                        <tr>
                            <th class="{{ $th }}">Karazana</th>
                            <th class="{{ $th }}">Marary mifandray</th>
                            <th class="{{ $th }}">Iza</th>
                            <th class="{{ $th }}">Anton'ny</th>
                            <th class="{{ $th }}">Vola</th>
                            <th class="{{ $th }}">Daty</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y">
                        @foreach($entreesFinancieres as $e)
                            <tr>
                                <td class="{{ $td }}">{{ $e->type_label }}</td>
                                <td class="{{ $td }}">{{ $e->malade_nom ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $e->nom ?? '—' }}</td>
                                <td class="{{ $td }}">{{ $e->motif ?? '—' }}</td>
                                <td class="{{ $td }}">{{ number_format((float) $e->montant, 0, ',', ' ') }}</td>
                                <td class="{{ $td }}">{{ $e->date }}</td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
            {{ $entreesFinancieres->links() }}
        @endif
    </div>

</x-layout-base>

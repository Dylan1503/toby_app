<!-- À copier dans : resources/views/toby/toby-mobile-detail.blade.php -->
<x-layout-base :titre="$title">

    <div class="flex flex-wrap items-center justify-between gap-3">
        <h3 class="text-lg font-semibold text-gray-700">
            <span class="fas {{ $icon }}"></span> {{ $title }} — {{ $toby->NomToby }}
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

    {{-- Format titre + détails (revenu en place le 2026-10-27 : l'essai
         suivant en tableau large à défilement horizontal était moins bien
         reçu que celui-ci). La première colonne de chaque section (déjà la
         plus identifiante — nom, mpiandry, type...) sert de titre en gras,
         le reste tient sur une seule ligne grise séparée par « · ». Rien
         n'est caché, juste compact. Une seule vue pour les 11 sections :
         s'applique partout d'un coup. --}}
    @php
        $primaryCol = $columns[0] ?? null;
        $secondaryColumns = array_slice($columns, 1);
    @endphp
    <div class="{{ $card }}">
        @if($rows->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy.</div>
        @else
            <div style="display:flex; flex-direction:column; gap:8px;">
                @foreach($rows as $row)
                    {{-- `_link` (voir MobileDataController::sections, clé
                         `rowLink`) : la fiche entière devient cliquable, par
                         exemple une formation vers la liste de ses présents. --}}
                    @if(isset($row->_link))
                        <a href="{{ $row->_link }}" style="display:block; text-decoration:none; color:inherit; border:1px solid #e5e7eb; border-radius:8px; padding:10px 12px;">
                    @else
                        <div style="border:1px solid #e5e7eb; border-radius:8px; padding:10px 12px;">
                    @endif
                        {{-- `raw` (optionnel sur une colonne) : son `render`
                             construit lui-même du HTML sûr (ex. un lien vers
                             la fiche Mpiandry, échappé à la main avec `e()`
                             dans le contrôleur) plutôt qu'un simple texte à
                             échapper automatiquement ici — voir
                             `formationPresences()`. Résolu en PHP avant
                             l'affichage (pas plusieurs @if/@else sur une
                             même ligne, qui a cassé la compilation Blade au
                             premier essai — ParseError "unexpected token
                             else", constaté en direct le 2026-10-28). --}}
                        @php
                            $primaryHtml = $primaryCol
                                ? (($primaryCol['raw'] ?? false)
                                    ? ($primaryCol['render'])($row)
                                    : e(($primaryCol['render'])($row)))
                                : null;
                        @endphp
                        @if($primaryHtml !== null)
                            <div style="font-weight:600; font-size:15px;">{!! $primaryHtml !!}</div>
                        @endif
                        @if(count($secondaryColumns) > 0)
                            <div style="color:#6b7280; font-size:13px; line-height:1.6; margin-top:2px;">
                                {{-- Libellé vide (ex. un statut déjà formé en
                                     phrase complète, comme pour un dirigeant) :
                                     pas de « : » devant, affiché tel quel. --}}
                                @foreach($secondaryColumns as $col)
                                    @php
                                        $colHtml = ($col['raw'] ?? false)
                                            ? ($col['render'])($row)
                                            : e(($col['render'])($row));
                                    @endphp
                                    <span>
                                        @if($col['label'] !== '')
                                            {{ $col['label'] }} :
                                        @endif
                                        {!! $colHtml !!}
                                    </span>@if(!$loop->last)&nbsp;·&nbsp;@endif
                                @endforeach
                            </div>
                        @endif
                    @if(isset($row->_link))
                        </a>
                    @else
                        </div>
                    @endif
                @endforeach
            </div>
            {{ $rows->links() }}
        @endif
    </div>

</x-layout-base>

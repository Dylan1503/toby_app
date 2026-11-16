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
        $empty = 'text-xs text-gray-500 italic';
    @endphp

    {{-- Sary : envoyées par le téléphone (SyncController::uploadPhoto) ou
         ajoutées ici même (TobyPhotoController). La gestion (formulaires
         ci-dessous) est réservée à TeamTech au niveau des routes
         (routes/web.php) — comme ailleurs sur ce site (ex. toby.edit),
         les boutons restent affichés à tout utilisateur connecté plutôt que
         cachés en Blade ; un utilisateur non autorisé qui les utilise est
         bloqué par le middleware de la route.

         Style en ligne partout, volontairement (pas de classes Tailwind
         nouvelles) : ce site utilise un CSS Tailwind déjà compilé à
         l'avance, qui ne connaît que les classes présentes quelque part
         ailleurs sur le site au moment de sa génération — une classe neuve
         introduite ici (ex. `bg-gray-700`) ne produit aucun style, même si
         le HTML est correct (constaté en direct le 2026-10-27 : bouton
         présent dans la page mais invisible). Seules `$card`/`$sectionTitle`/
         `$badge`/`$empty` restent des classes Tailwind, déjà utilisées
         ailleurs sur cette même page — donc déjà dans le CSS compilé. --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-images"></span> Sary <span class="{{ $badge }}">{{ $photos->count() }}</span></div>

        {{-- Affiché directement ici, sans dépendre du système de notification
             du site (flasher, cassé sur cette page — vendor/flasher/flasher.min.js
             en 404) : sinon, une erreur de validation (fichier pas une image,
             trop gros...) redirigeait silencieusement sans aucun message. --}}
        {{-- `sary_status`, pas `status` : cette dernière clé est probablement
             déjà utilisée ailleurs sur le site pour ses propres messages (vu
             en direct le 2026-10-27 : notre bandeau affichait aussi des
             messages sans rapport, visiblement flashés par d'autres pages). --}}
        @if(session('sary_status'))
            <div id="sarytStatus" style="display:flex; align-items:center; gap:8px; background:#ecfdf5; color:#065f46; border:1px solid #a7f3d0; border-radius:8px; padding:9px 14px; font-size:13px;">
                <span class="fas fa-circle-check"></span> {{ session('sary_status') }}
            </div>
        @endif
        @if($errors->any())
            <div id="sarytStatus" style="display:flex; align-items:center; gap:8px; background:#fef2f2; color:#991b1b; border:1px solid #fecaca; border-radius:8px; padding:9px 14px; font-size:13px;">
                <span class="fas fa-circle-exclamation"></span>
                <span>
                    @foreach($errors->all() as $error)
                        {{ $error }}<br>
                    @endforeach
                </span>
            </div>
        @endif
        @if(session('sary_status') || $errors->any())
            {{-- Disparaît tout seul après quelques secondes, plutôt que de
                 rester affiché indéfiniment tant que la page n'est pas
                 rechargée (constaté en direct le 2026-10-27). --}}
            <script>
                setTimeout(function () {
                    const el = document.getElementById('sarytStatus');
                    if (el) el.style.display = 'none';
                }, 4000);
            </script>
        @endif

        {{-- Grille façon galerie photo, pure : plus aucun bouton visible sur
             les vignettes (Modifier/Supprimer donnaient un look "panneau
             d'administration", pas une galerie — demandé en direct le
             2026-10-28). Soloy/Fafao vivent maintenant dans le visualiseur
             plein écran (voir plus bas) : les formulaires restent ici,
             cachés, juste déclenchés depuis là-bas via leur id. --}}
        <div style="display:grid; grid-template-columns:repeat(auto-fill, minmax(130px, 1fr)); gap:14px; margin-top:4px;">
            @foreach($photos as $p)
                <div class="sarytTile" style="position:relative; border-radius:12px; overflow:hidden; box-shadow:0 2px 6px rgba(0,0,0,0.12); transition:transform .15s ease, box-shadow .15s ease;">
                    <img src="{{ route('toby.photo.file', ['idToby' => $p->id_toby, 'filename' => $p->chemin]) }}"
                         style="width:100%; aspect-ratio:1/1; object-fit:cover; display:block; cursor:pointer;"
                         alt="Sarin'ny Toby" onclick="sarytOpen({{ $loop->index }})">

                    {{-- Cachés : déclenchés depuis le visualiseur (sarytTriggerSoloy/Fafao), pas affichés ici. --}}
                    <form id="sarytEditForm{{ $loop->index }}" action="{{ route('toby.photos.update', ['id' => $id, 'photo' => $p->id]) }}"
                          method="POST" enctype="multipart/form-data" style="display:none;">
                        @csrf
                        <input type="file" name="photo" accept="image/*" onchange="this.form.submit()">
                    </form>
                    <form id="sarytDeleteForm{{ $loop->index }}" action="{{ route('toby.photos.delete', ['id' => $id, 'photo' => $p->id]) }}"
                          method="POST" style="display:none;">
                        @csrf
                        @method('DELETE')
                    </form>
                </div>
            @endforeach

            <form action="{{ route('toby.photos.store', ['id' => $id]) }}" method="POST" enctype="multipart/form-data" style="margin:0;">
                @csrf
                <label style="cursor:pointer; aspect-ratio:1/1; border-radius:12px; border:2px dashed #d1d5db; color:#6b7280; display:flex; flex-direction:column; align-items:center; justify-content:center; gap:6px; transition:border-color .15s ease, color .15s ease;">
                    <span class="fas fa-plus" style="font-size:20px;"></span>
                    <span style="font-size:12px; font-weight:600;">Ampio</span>
                    <input type="file" name="photo" accept="image/*" required style="display:none;" onchange="this.form.submit()">
                </label>
            </form>
        </div>

        @if($photos->isEmpty())
            <div class="{{ $empty }}">Mbola tsy misy sary.</div>
        @endif

        <style>
            .sarytTile:hover { transform: scale(1.03); box-shadow: 0 8px 18px rgba(0,0,0,0.18); }
        </style>
    </div>

    {{-- Visualiseur plein écran des Sary (cliquer une vignette ci-dessus
         l'ouvre) : clic sur une photo, parcourir au clavier (flèches,
         Échap) ou avec les boutons ‹ ›, comme un album de souvenirs. Soloy/
         Fafao vivent ici (pas sur les vignettes, qui restent une grille
         pure) : deux icônes à côté du bouton fermer, qui déclenchent le
         formulaire caché de la photo actuellement affichée — demandé en
         direct le 2026-10-28 pour que la galerie "attire l'œil" sans avoir
         l'air d'un panneau d'administration. Pure JavaScript (pas Alpine,
         qui ne s'initialise pas correctement sur cette page) pour ne
         dépendre d'aucune librairie du site. --}}
    @if($photos->isNotEmpty())
        <div id="saryLightbox" style="display:none; opacity:0; transition:opacity .15s ease; position:fixed; inset:0; z-index:9999; background:rgba(0,0,0,0.9); align-items:center; justify-content:center; flex-direction:column;">
            <div style="position:absolute; top:16px; left:20px; display:flex; gap:10px;">
                <button onclick="sarytTriggerEdit()" aria-label="Soloy" title="Soloy"
                        style="width:38px; height:38px; border-radius:999px; background:rgba(255,255,255,0.15); border:none; color:#fff; font-size:15px; cursor:pointer; display:flex; align-items:center; justify-content:center;">
                    <span class="fas fa-pen"></span>
                </button>
                <button onclick="sarytTriggerDelete()" aria-label="Fafao" title="Fafao"
                        style="width:38px; height:38px; border-radius:999px; background:rgba(255,255,255,0.15); border:none; color:#f87171; font-size:15px; cursor:pointer; display:flex; align-items:center; justify-content:center;">
                    <span class="fas fa-trash"></span>
                </button>
            </div>
            <button onclick="sarytClose()" aria-label="Akatony"
                    style="position:absolute; top:16px; right:20px; background:none; border:none; color:#fff; font-size:32px; line-height:1; cursor:pointer;">&times;</button>
            <div style="display:flex; align-items:center; gap:16px; max-width:95vw;">
                <button onclick="sarytPrev()" aria-label="Teo aloha"
                        style="background:none; border:none; color:#fff; font-size:40px; line-height:1; cursor:pointer; padding:8px;">&lsaquo;</button>
                <img id="saryLightboxImg" src="" alt="Sarin'ny Toby"
                     style="max-width:85vw; max-height:80vh; object-fit:contain; border-radius:4px;">
                <button onclick="sarytNext()" aria-label="Manaraka"
                        style="background:none; border:none; color:#fff; font-size:40px; line-height:1; cursor:pointer; padding:8px;">&rsaquo;</button>
            </div>
            <div id="saryLightboxCount" style="color:#d1d5db; font-size:13px; margin-top:12px;"></div>
        </div>
        <script>
            const sarytUrls = [
                @foreach($photos as $p)
                    @json(route('toby.photo.file', ['idToby' => $p->id_toby, 'filename' => $p->chemin])),
                @endforeach
            ];
            let sarytIndex = 0;

            function sarytRender() {
                document.getElementById('saryLightboxImg').src = sarytUrls[sarytIndex];
                document.getElementById('saryLightboxCount').textContent =
                    (sarytIndex + 1) + ' / ' + sarytUrls.length;
            }
            function sarytOpen(i) {
                sarytIndex = i;
                sarytRender();
                const el = document.getElementById('saryLightbox');
                el.style.display = 'flex';
                requestAnimationFrame(function () { el.style.opacity = '1'; });
            }
            function sarytClose() {
                const el = document.getElementById('saryLightbox');
                el.style.opacity = '0';
                setTimeout(function () { el.style.display = 'none'; }, 150);
            }
            function sarytNext() {
                sarytIndex = (sarytIndex + 1) % sarytUrls.length;
                sarytRender();
            }
            function sarytPrev() {
                sarytIndex = (sarytIndex - 1 + sarytUrls.length) % sarytUrls.length;
                sarytRender();
            }
            function sarytTriggerEdit() {
                document.getElementById('sarytEditForm' + sarytIndex)
                    .querySelector('input[type=file]').click();
            }
            function sarytTriggerDelete() {
                if (!confirm('Fafao ity sary ity?')) return;
                document.getElementById('sarytDeleteForm' + sarytIndex).submit();
            }
            document.addEventListener('keydown', function (e) {
                if (document.getElementById('saryLightbox').style.display !== 'flex') return;
                if (e.key === 'Escape') sarytClose();
                if (e.key === 'ArrowRight') sarytNext();
                if (e.key === 'ArrowLeft') sarytPrev();
            });
        </script>
    @endif

    {{-- Identité du Toby : Tantara — juste un lien ici (comme les autres
         sections), toutes les infos vivent sur sa propre page
         (tantaraDetail), demandé en direct le 2026-10-28 car tout afficher
         d'entrée surchargeait la page principale. --}}
    <a href="{{ route('toby.mobile.tantara', ['id' => $id]) }}"
       class="{{ $card }}" style="display:block; text-decoration:none; color:inherit;">
        <div style="display:flex; align-items:center; justify-content:space-between; gap:8px;">
            <div class="{{ $sectionTitle }}"><span class="fas fa-book"></span> Tantara</div>
            <span class="fas fa-chevron-right" style="color:#9ca3af; font-size:13px;"></span>
        </div>
        @if(!$tantara)
            <div class="{{ $empty }}" style="margin-top:6px;">Mbola tsy nalefa.</div>
        @endif
    </a>

    {{-- Birao : toujours les 7 postes (voir MobileDataController::index),
         poste + nom du titulaire comme BiraoScreen côté app — le reste
         (église, contact, Mpitandrina/Mpiandry) vit sur la fiche du poste
         (biraoDetail). Demandé en direct le 2026-10-28. --}}
    <div class="{{ $card }}">
        <div class="{{ $sectionTitle }}"><span class="fas fa-users"></span> Birao</div>
        <div style="display:flex; flex-direction:column; gap:8px;">
            @foreach($birao as $b)
                <a href="{{ route('toby.mobile.birao', ['id' => $id, 'poste' => $b['poste']]) }}"
                   style="display:block; text-decoration:none; color:inherit; border:1px solid #e5e7eb; border-radius:8px; padding:10px 12px;">
                    <div style="font-weight:600; font-size:15px;">{{ \App\Http\Controllers\MobileDataController::biraoPosteLabel($b['poste']) }}</div>
                    <div style="color:#6b7280; font-size:13px; margin-top:2px;">{{ $b['row']->anarana ?? 'Mbola tsy voafenoina.' }}</div>
                </a>
            @endforeach
        </div>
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

    {{-- Une carte-lien par section tabulaire (voir MobileDataController::sections)
         vers sa propre page : avant, tous ces tableaux étaient empilés ici
         même, ce qui surchargeait visuellement un écran de téléphone
         (constaté en direct le 2026-10-27). --}}
    @foreach($sections as $slug => $def)
        <a href="{{ route('toby.mobile.detail', ['id' => $id, 'section' => $slug]) }}"
           class="{{ $card }}" style="display:block; text-decoration:none; color:inherit;">
            <div style="display:flex; align-items:center; justify-content:space-between; gap:8px;">
                <div class="{{ $sectionTitle }}"><span class="fas {{ $def['icon'] }}"></span> {{ $def['title'] }} <span class="{{ $badge }}">{{ $counts[$slug] }}</span></div>
                <span class="fas fa-chevron-right" style="color:#9ca3af; font-size:13px;"></span>
            </div>
            @if($counts[$slug] === 0)
                <div class="{{ $empty }}" style="margin-top:6px;">Mbola tsy misy.</div>
            @endif
        </a>
    @endforeach

</x-layout-base>

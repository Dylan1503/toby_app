<?php

use App\Http\Controllers\ProfileController;
use App\Http\Controllers\FoibeController;
use App\Http\Controllers\SynodaController;
use App\Http\Controllers\TobyController;
use App\Http\Controllers\FiangonanaController;
use App\Http\Controllers\MpiandryController;
use App\Http\Controllers\EvenementController;
use App\Http\Controllers\PresenceController;
use App\Http\Controllers\UtilisateurController;

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('auth.login');
});

Route::middleware('auth')->group(function () {

    //Foibe
    Route::controller(FoibeController::class)->group(function(){
        Route::get('/', 'index')->name('foibe');
        Route::get('/foibe', 'index')->name('foibe');
    });

    //Synodamparitany
    Route::controller(SynodaController::class)->group(function(){
        Route::get('/synodamparitany', 'index')->name('synodamparitany');
        Route::post('/synodamparitany', 'search')->name('synodamparitany.search');
        Route::get('/synodamparitany/hampiditra', 'create')->name('synodamparitany.create')->middleware('TeamTech');
        Route::patch('/synodamparitany/hampiditra', 'add')->name('synodamparitany.add')->middleware('TeamTech');
        Route::get('/synodamparitany/{id}', 'show')->name('synodamparitany.show');
        Route::get('/synodamparitany/hanova/{id}', 'edit')->name('synodamparitany.edit')->middleware('TeamTech');
        Route::patch('/synodamparitany/hanova/{id}', 'update')->name('synodamparitany.update')->middleware('TeamTech');
        Route::delete('/synodamparitany/hanova/{id}', 'destroy')->name('synodamparitany.delete')->middleware('TeamTech');
    });

    //Toby
    Route::controller(TobyController::class)->group(function(){
        Route::get('/toby', 'index')->name('toby');
        Route::post('/toby', 'search')->name('toby.search');
        Route::get('/toby/hampiditra','create')->name('toby.create')->middleware('TeamTech');
        Route::patch('/toby/hampiditra','add')->name('toby.add')->middleware('TeamTech');
        Route::get('/toby/{id}','show')->name('toby.show');
        Route::get('/toby/hanova/{id}','edit')->name('toby.edit')->middleware('TeamTech');
        Route::patch('/toby/hanova/{id}','update')->name('toby.update')->middleware('TeamTech');
        Route::delete('/toby/hanova/{id}','destroy')->name('toby.delete')->middleware('TeamTech');
        Route::get('/toby/sp', 'tobySp')->name('toby.sp');
        Route::get('/toby/{id}/mobile', [\App\Http\Controllers\MobileDataController::class, 'index'])->name('toby.mobile');

        // Tantara (voir MobileDataController::tantaraDetail) : la page
        // principale ne montre plus qu'un lien. Déclarée avant la route
        // générique {section} ci-dessous, sinon "tantara" y serait intercepté
        // (il correspond au motif [a-z-]+) et detail() répondrait 404, puisque
        // "tantara" n'est pas une clé de sections().
        Route::get('/toby/{id}/mobile/tantara', [\App\Http\Controllers\MobileDataController::class, 'tantaraDetail'])
            ->name('toby.mobile.tantara');

        // Une page par section (voir MobileDataController::sections) : les
        // tableaux ne sont plus tous empilés sur la page ci-dessus (surchargeait
        // visuellement un écran de téléphone, constaté en direct le 2026-10-27).
        Route::get('/toby/{id}/mobile/{section}', [\App\Http\Controllers\MobileDataController::class, 'detail'])
            ->where('section', '[a-z-]+')
            ->name('toby.mobile.detail');

        // Les présents à une formation précise (voir MobileDataController::
        // formationPresences) : regroupe les présences sous leur formation
        // au lieu d'une section globale qui répétait le titre sur chaque ligne.
        Route::get('/toby/{id}/mobile/formations/{formationUuid}/presences', [\App\Http\Controllers\MobileDataController::class, 'formationPresences'])
            ->where('formationUuid', '[0-9a-fA-F-]{36}')
            ->name('toby.mobile.formation.presences');

        // Fiche d'un malade (voir MobileDataController::maladeDetail) : la
        // liste ne montre plus que le nom, le reste vit ici.
        Route::get('/toby/{id}/mobile/malades/{maladeUuid}', [\App\Http\Controllers\MobileDataController::class, 'maladeDetail'])
            ->where('maladeUuid', '[0-9a-fA-F-]{36}')
            ->name('toby.mobile.malade');

        // Fiche d'un dirigeant (voir MobileDataController::dirigeantDetail) :
        // la liste ne montre plus que le nom + un statut, le reste vit ici.
        Route::get('/toby/{id}/mobile/dirigeants/{dirigeantUuid}', [\App\Http\Controllers\MobileDataController::class, 'dirigeantDetail'])
            ->where('dirigeantUuid', '[0-9a-fA-F-]{36}')
            ->name('toby.mobile.dirigeant');

        // Fiche d'un membre du Birao (voir MobileDataController::
        // biraoDetail) : la page principale ne montre plus que poste + nom.
        Route::get('/toby/{id}/mobile/birao/{poste}', [\App\Http\Controllers\MobileDataController::class, 'biraoDetail'])
            ->where('poste', '[a-z_0-9]+')
            ->name('toby.mobile.birao');

        // Fiche d'un type d'Adidy (voir MobileDataController::
        // typeAdidyDetail) : la liste ne montre plus que nom + résumé.
        Route::get('/toby/{id}/mobile/types-adidy/{typeUuid}', [\App\Http\Controllers\MobileDataController::class, 'typeAdidyDetail'])
            ->where('typeUuid', '[0-9a-fA-F-]{36}')
            ->name('toby.mobile.type-adidy');

        // Les membres d'un séjour précis (voir MobileDataController::
        // presencesMpiandryGroupDetail) : Fahatongavan'ny Mpiandry ne montre
        // plus que les dates + un total, pas les mpiandry un par un.
        Route::get('/toby/{id}/mobile/presences-mpiandry/{entryDay}/{exitDay}', [\App\Http\Controllers\MobileDataController::class, 'presencesMpiandryGroupDetail'])
            ->where('entryDay', '\d{4}-\d{2}-\d{2}')
            ->where('exitDay', '(\d{4}-\d{2}-\d{2}|mbola-eto)')
            ->name('toby.mobile.presences.group');

        // Les versements d'un payeur précis (voir MobileDataController::
        // versementsAdidyForPayer) : Fandoavana Adidy ne montre plus que les
        // payeurs, pas une ligne par versement.
        Route::get('/toby/{id}/mobile/versements-adidy/{type}/{payerId}', [\App\Http\Controllers\MobileDataController::class, 'versementsAdidyForPayer'])
            ->where('type', 'mpiandry|fiangonana')
            ->whereNumber('payerId')
            ->name('toby.mobile.versements.payer');

        // Galerie de photos (voir TobyPhotoController) : consultée sur la page
        // ci-dessus (simple auth), mais gérée (ajout/remplacement/suppression)
        // seulement par TeamTech, comme les autres écritures de ce groupe.
        Route::post('/toby/{id}/photos', [\App\Http\Controllers\TobyPhotoController::class, 'store'])->name('toby.photos.store')->middleware('TeamTech');
        Route::post('/toby/{id}/photos/{photo}', [\App\Http\Controllers\TobyPhotoController::class, 'update'])->name('toby.photos.update')->middleware('TeamTech');
        Route::delete('/toby/{id}/photos/{photo}', [\App\Http\Controllers\TobyPhotoController::class, 'destroy'])->name('toby.photos.delete')->middleware('TeamTech');

        // Sert le fichier lui-même (voir MobileDataController::photo) : jamais
        // un chemin public/ statique, voir le commentaire sur cette méthode.
        // Contraintes sur les paramètres : jamais un chemin construit à la
        // main par un visiteur qui sorte de ce que nos propres contrôleurs
        // écrivent (uuid ou Str::random(20) + extension connue).
        Route::get('/toby-photo/{idToby}/{filename}', [\App\Http\Controllers\MobileDataController::class, 'photo'])
            ->whereNumber('idToby')
            ->where('filename', '[A-Za-z0-9_.-]+')
            ->name('toby.photo.file');

    });

    //Fiangonana
    Route::controller(FiangonanaController::class)->group(function(){
        Route::get('/fiangonana', 'index')->name('fiangonana');
        Route::post('/fiangonana', 'search')->name('fiangonana.search');
        Route::get('/fiangonana/hampiditra','create')->name('fiangonana.create')->middleware('TeamTech');
        Route::patch('/fiangonana/hampiditra','add')->name('fiangonana.add')->middleware('TeamTech');
        Route::get('/fiangonana/{id}','show')->name('fiangonana.show');
        Route::get('/fiangonana/hanova/{id}','edit')->name('fiangonana.edit')->middleware('TeamTech');
        Route::patch('/fiangonana/hanova/{id}','update')->name('fiangonana.update')->middleware('TeamTech');
        Route::delete('/fiangonana/hanova/{id}','destroy')->name('fiangonana.delete')->middleware('TeamTech');
    });

    //Mpiandry
    Route::controller(MpiandryController::class)->group(function(){
        Route::get('/mpiandry', 'index')->name('mpiandry');
        Route::post('/mpiandry', 'search')->name('mpiandry.search');
        Route::get('/mpiandry/sp','mpiandrySP')->name('mpiandry.sp');
        Route::get('/mpiandry/hampiditra','create')->name('mpiandry.create')->middleware('TeamSaisie');
        Route::patch('/mpiandry/hampiditra','add')->name('mpiandry.add')->middleware('TeamSaisie');
        Route::get('/mpiandry/import','importMpiandryForm')->name('mpiandry.import')->middleware('TeamTech');
        Route::post('/mpiandry/import','importMpiandry')->name('mpiandry.upload')->middleware('TeamTech');
        Route::delete('/mpiandry/import/{id}','destroyLastImportation')->name('mpiandry.importCancel')->middleware('TeamTech');
        Route::get('/mpiandry/export/{sp}','exportMpiandry')->name('mpiandry.export')->middleware('TeamTech');
        Route::get('/mpiandry/{id}','show')->name('mpiandry.show');
        Route::get('/mpiandry/hanova/{id}','edit')->name('mpiandry.edit')->middleware('TeamSaisie');
        Route::patch('/mpiandry/hanova/{id}','update')->name('mpiandry.update')->middleware('TeamSaisie');
        Route::delete('/mpiandry/hanova/{id}','destroy')->name('mpiandry.delete')->middleware('TeamTech');
        Route::get('/mpiandry/sp/{sp}','mpiandrySPlinks')->name('mpiandry.print')->middleware('TeamTech');
        Route::delete('/mpiandry/sp/hanidy/{sp}','verrouillerNumero')->name('mpiandry.verrouiller')->middleware('TeamTech');
        Route::delete('/mpiandry/sp/hamafa/{sp}','deleteMpiandrySP')->name('mpiandry.deleteSP')->middleware('TeamTech');
        Route::get('/mpiandry/karatra/{sp}/{offset}/{id}','CartePNG')->name('mpiandry.carte')->middleware('TeamTech');
        Route::get('/mpiandry/sp/karatra/r/{sp}/{offset}/{id}','CartePNGR')->name('mpiandry.cartesr')->middleware('TeamTech');
        Route::get('/mpiandry/sp/karatra/v/{sp}/{offset}/{id}','CartePNGV')->name('mpiandry.cartesv')->middleware('TeamTech');
        Route::get('/mpiandry/sp/laharanaKaratra/{sp}','generateNumCarte')->name('mpiandry.numcarte')->middleware('TeamTech');

    });

    //Fiofanana (Evenement)
    Route::controller(EvenementController::class)->group(function(){
        Route::get('/fiofanana', 'index')->name('fiofanana');
        Route::post('/fiofanana', 'search')->name('fiofanana.search');
        Route::get('/fiofanana/hampiditra','create')->name('fiofanana.create')->middleware('TeamTech');
        Route::patch('/fiofanana/hampiditra','add')->name('fiofanana.add')->middleware('TeamTech');
        Route::get('/fiofanana/{id}','show')->name('fiofanana.show');
        Route::get('/fiofanana/hanova/{id}','edit')->name('fiofanana.edit')->middleware('TeamTech');
        Route::patch('/fiofanana/hanova/{id}','update')->name('fiofanana.update')->middleware('TeamTech');
        Route::delete('/fiofanana/hanova/{id}','destroy')->name('fiofanana.delete')->middleware('TeamTech');
    });

    //Fahatongavana (Presence)
    Route::controller(PresenceController::class)->group(function(){
        Route::get('/fahatongavana', 'index')->name('fahatongavana');
        Route::post('/fahatongavana', 'search')->name('fahatongavana.search');
        Route::get('/fahatongavana/hampiditra','create')->name('fahatongavana.create')->middleware('TeamTech');
        Route::patch('/fahatongavana/hampiditra','add')->name('fahatongavana.add')->middleware('TeamTech');
        Route::get('/fahatongavana/{id}/{sp}','show')->name('fahatongavana.show');
        Route::get('/fahatongavana/{id}','presenceSP')->name('fahatongavana.sp');
        Route::post('/fahatongavana/{id}/{sp}','searchShow')->name('fahatongavana.searchShow');
        Route::get('/fahatongavana/{idpresence}/{id}/{sp}', 'showMpiandry')->name('fahatongavana.showMpiandry');
        Route::get('/fahatongavana/hanova/{idpresence}/{id}/{sp}','edit')->name('fahatongavana.edit')->middleware('TeamTech');
        Route::patch('/fahatongavana/hanova/{idpresence}/{id}/{sp}','update')->name('fahatongavana.update')->middleware('TeamTech');
        Route::delete('/fahatongavana/hanova/{idpresence}/{id}/{sp}','destroy')->name('fahatongavana.delete')->middleware('TeamTech');
    });

    //Utilisateur
    Route::controller(UtilisateurController::class)->group(function(){
        Route::get('/utilisateur/refuse','refused')->name('utilisateur.refused');
        Route::get('/utilisateur', 'index')->name('utilisateur');
        Route::post('/utilisateur', 'search')->name('utilisateur.search');
        Route::get('/utilisateur/hampiditra', 'create')->name('utilisateur.create')->middleware('TeamTech');
        Route::patch('/utilisateur/hampiditra', 'add')->name('utilisateur.add')->middleware('TeamTech');
        Route::get('/utilisateur/{id}', 'show')->name('utilisateur.show');
        Route::get('/utilisateur/hanova/{id}', 'edit')->name('utilisateur.edit')->middleware('TeamTech');
        Route::patch('/utilisateur/hanova/{id}', 'update')->name('utilisateur.update')->middleware('TeamTech');
        Route::delete('/utilisateur/hanova/{id}', 'destroy')->name('utilisateur.delete')->middleware('TeamTech');

    });

    //Profile
    Route::controller(ProfileController::class)->group(function(){
        Route::get('/profile/create','create')->name('profile.create');
        Route::post('/profile/create','add')->name('profile.add');
        Route::get('/profile/edit', 'edit')->name('profile.edit');
        Route::patch('/profile/edit', 'update')->name('profile.update');
        Route::delete('/profile', 'destroy')->name('profile.destroy');
    });

});

require __DIR__.'/auth.php';
require __DIR__.'/api.php';

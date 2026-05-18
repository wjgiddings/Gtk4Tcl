// Gtk4Tcl - A modern GTK4 bridge for Tcl.
// Copyright 2026 William Giddings <gtk4tcl@gmail.com>
// 
// This program is free software; you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation; either version 3 of the License, or
// (at your option) any later version.
// 
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
// 
// You should have received a copy of the GNU General Public License
// along with this program; if not, write to the Free Software
// Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston,
// MA 02110-1301, USA.
//REF: Gtk4Tcl_Data.tcl
namespace eval gcl {
    variable project_root ""
    set project_root [file normalize [file join [file dirname [info script]] ..]]
// @cond
// --- Sample Texts ---
    variable samples
    set samples(lorem) "Lorem ipsum dolor sit amet, ut mel viris alienum suscipit, mea enim recteque constituam te. Nec no vocibus suscipit, usu laudem regione ei. Eos dicit numquam repudiare no, ius ea dictas eloquentiam, tritani interesset duo no. Legere laoreet minimum eam ex. Ex mea magna augue.\nAd sensibus delicata pro. Pri sanctus detracto mandamus te, ne elit vocent mea, nostro adipisci liberavisse usu at. An vis veri incorrupte, mea quis graece timeam no, ex copiosae petentium ullamcorper eos. Dolorem hendrerit sed ad. Mea expetenda vituperata ne, nemore feugait sit ea.\nAd his legere virtute, docendi dissentiunt efficiantur mei at. Pro id legimus propriae torquatos. No usu legere alterum mandamus. At nominati intellegebat eos.\nPri in omittam intellegat quaerendum, mei detracto principes rationibus at. Summo possit semper eos an. Mei in menandri interesset, ad qui erant soleat debitis. Qui in exerci animal dolorum, cum summo choro deterruisset ea. Dicit phaedrum per et. Vivendo patrioque ad pri, commodo omnesque per te, legimus eligendi et sit.\nQuo ut animal aeterno prodesset. Usu eu delenit mediocritatem, habemus menandri sea in. Pro tation voluptaria ad. Ius ut delenit civibus recteque, recteque gubergren mei id.\n"
    set samples(verse,1) " <b><big>Remember</big></b>\n\nRemember me when I am gone away,\nGone far away into the silent land;\nWhen you can no more hold me by the hand,\nNor I half turn to go yet turning stay.\nRemember me when no more day by day\nYou tell me of our future that you plann'd:\nOnly remember me; you understand\nIt will be late to counsel then or pray.\nYet if you should forget me for a while\nAnd afterwards remember, do not grieve:\nFor if the darkness and corruption leave\nA vestige of the thoughts that once I had,\nBetter by far you should forget and smile\nThan that you should remember and be sad.\n\n<i>Christina Rossetti (1830–1894) </i>\n"
    set samples(verse,2) " <b><big>The Tyger</big></b>\nBy William Blake\n\nTyger Tyger, burning bright,\nIn the forests of the night;\nWhat immortal hand or eye,\nCould frame thy fearful symmetry?\n\nIn what distant deeps or skies. \nBurnt the fire of thine eyes?\nOn what wings dare he aspire?\nWhat the hand, dare seize the fire?\n\nAnd what shoulder, & what art,\nCould twist the sinews of thy heart?\nAnd when thy heart began to beat,\nWhat dread hand? & what dread feet?\n\nWhat the hammer? what the chain,\nIn what furnace was thy brain?\nWhat the anvil? what dread grasp,\nDare its deadly terrors clasp!\n\nWhen the stars threw down their spears\nAnd water'd heaven with their tears:\nDid he smile his work to see?\nDid he who made the Lamb make thee?\n\nTyger Tyger burning bright,\nIn the forests of the night:\nWhat immortal hand or eye,\nDare frame thy fearful symmetry?\n"
    set samples(verse,3) "<b><big>prajñāpāramita-hṛdayam sūtra</big></b>\n\noṃ namo bhagavatyai ārya prajñāpāramitāyai!\n\nārya-avalokiteśvaro bodhisattvo gambhīrāṃ prajñāpāramitā caryāṃ caramāṇo vyavalokayati sma:\npanca-skandhās tāṃś ca svābhava śūnyān paśyati sma.\niha śāriputra: rūpaṃ śūnyatā śūnyataiva rūpaṃ;\nrūpān na pṛthak śūnyatā śunyatāyā na pṛthag rūpaṃ; \nyad rūpaṃ sā śūnyatā; ya śūnyatā tad rūpaṃ.\nevam eva vedanā saṃjñā saṃskāra vijñānaṃ.\niha śāriputra: sarva-dharmāḥ śūnyatā-lakṣaṇā, anutpannā aniruddhā, amalā avimalā, anūnā aparipūrṇāḥ.\ntasmāc chāriputra śūnyatayāṃ na rūpaṃ na vedanā na saṃjñā na saṃskārāḥ na vijñānam.\nna cakṣuḥ-śrotra-ghrāna-jihvā-kāya-manāṃsi.\nna rūpa-śabda-gandha-rasa-spraṣṭavaya-dharmāh.\nNa cakṣūr-dhātur. yāvan na manovijñāna-dhātuḥ.\na-avidyā na-avidyā-kṣayo.\nyāvan na jarā-maraṇam na jarā-maraṇa-kṣayo.\nna duhkha-samudaya-nirodha-margā.\nNa jñānam, na prāptir na-aprāptiḥ.\ntasmāc chāriputra aprāptitvād bodhisattvasya prajñāpāramitām āśritya viharatyacittāvaraṇaḥ.\ncittāvaraṇa-nāstitvād atrastro viparyāsa-atikrānto niṣṭhā-nirvāṇa-prāptaḥ.\ntryadhva-vyavasthitāḥ sarva-buddhāḥ prajñāpāramitām āśrityā-anuttarāṃ samyaksambodhim abhisambuddhāḥ.\ntasmāj jñātavyam: prajñāpāramitā mahā-mantro mahā-vidyā mantro 'nuttara-mantro samasama-mantraḥ, sarva duḥkha praśamanaḥ,\nsatyam amithyatāt. prajñāpāramitāyām ukto mantraḥ.\n\ntadyathā: <b>gate gate pāragate pārasaṃgate bodhi svāhā.</b>\n\niti prajñāpāramitā-hṛdayam samāptam."
    set samples(verse,4) "道可道，非恆道；\n名可名，非恆名。\n無名天地之始；\n有名萬物之母。\n故，\n恆無欲也，以觀其妙；\n恆有欲也，以觀其徼。\n此兩者同出而異名，\n同謂之玄。\n玄之又玄，眾妙之門。\n\n天下皆知美之爲美，\n斯惡已；\n皆知善之爲善，\n斯不善已。\n故\n有無相生，\n難易相成，\n長短相形，\n高下相傾，\n音聲相和，\n前後相隨。\n是以\n聖人處無爲之事，\n行不言之敎，\n萬物作焉而不辭，\n生而不有，\n爲而不恃，\n功成而弗居。\n夫唯弗居，是以不去。\n"
    set samples(verse,5) "<b><big>My Mind to me a Kingdom is</big></b>\nMy mind to me a kingdom is;\n       Such perfect joy therein I find\n   That it excels all other bliss\n       Which God or nature hath assign'd.\n   Though much I want that most would have,\n   Yet still my mind forbids to crave.\n\n   No princely port, nor wealthy store,\n       No force to win a victory,\n   No wily wit to salve a sore,\n      No shape to win a loving eye;\n  To none of these I yield as thrall,—\n  For why? my mind despise them all.\n\n  I see that plenty surfeit oft,\n      And hasty climbers soonest fall;\n  I see that such as are aloft\n      Mishap doth threaten most of all.\n  These get with toil and keep with fear;\n  Such cares my mind can never bear.\n\n  I press to bear no haughty sway,\n      I wish no more than may suffice,\n  I do no more than well I may,\n      Look, what I want my mind supplies.\n  Lo ! thus I triumph like a king,\n  My mind content with anything.\n\n  I laugh not at another's loss,\n      Nor grudge not at another's gain;\n  No worldly waves my mind can toss;\n      I brook that is another's bane.\n  I fear no foe, nor fawn on friend,\n  I loathe not life, nor dread mine end.\n\n  My wealth is health and perfect ease,\n      And conscience clear my chief defence;\n  I never seek by bribes to please,\n      Nor by desert to give offence.\n  Thus do I live, thus will I die,—\n  Would all did so as well as I\n\n<i>Sir Edward Dyer (1543-1607)</i>\n"
// @endcond
// --- CSS Blueprints ---
    variable blueprints
    set blueprints(aspectFrame) "aspectframe {\n    background-color: #212529;\n    border: 1px solid #343a40;\n    border-radius: 8px;\n}"
    set blueprints(button) "button {\n    padding: 4px 8px;\n}"
    set blueprints(text) "textview text {\n    font-family: monospace;\n}"
    set blueprints(entry) "entry {\n    min-height: 32px;\n}"
    set blueprints(window) "window {\n    background-color: @window_bg_color;\n}"
    set blueprints(scale) "scale trough {\n    background-color: #ddd;\n    border-radius: 5px;\n}\nscale slider {\n    background-color: #3584e4;\n    border-radius: 50%;\n    min-width: 18px;\n    min-height: 18px;\n}"
    set blueprints(checkButton) "checkbutton check {\n    min-width: 18px;\n    min-height: 18px;\n}"
    set blueprints(comboBox) "combobox {\n    padding: 2px 5px;\n}"
// --- Pango Markup Constants (Tag Definitions) ---
    variable default_tag_data
    set default_tag_data {
        "<h1>" {weight int 800 scale double 2.0}
        "<h2>" {weight int 700 scale double 1.7}
        "<h3>" {weight int 700 scale double 1.4}
        "<h4>" {weight int 700 scale double 1.2}
        "<h5>" {weight int 700 scale double 1.1}
        "<b>" {weight int 700}
        "<i>" {style int 2}
        "<u>" {underline int 1}
        "<s>" {strikethrough bool 1}
        "<small>" {scale double 0.83}
        "<big>" {scale double 1.2}
        "<tt>" {family string "monospace"}
        "<sub>" {rise int -5000 scale double 0.8}
        "<sup>" {rise int 5000 scale double 0.8}
        "<ul>" {underline int 1}
        "<note>" {background-rgba rgba "yellow" foreground-rgba rgba "black"}
        "<span color='black'>" {foreground-rgba rgba "black"}
        "<span color='blue'>" {foreground-rgba rgba "blue"}
        "<span color='cyan'>" {foreground-rgba rgba "cyan"}
        "<span color='gray'>" {foreground-rgba rgba "gray"}
        "<span color='green'>" {foreground-rgba rgba "green"}
        "<span color='magenta'>" {foreground-rgba rgba "magenta"}
        "<span color='orange'>" {foreground-rgba rgba "orange"}
        "<span color='red'>" {foreground-rgba rgba "red"}
        "<span color='white'>" {foreground-rgba rgba "white"}
        "<span color='yellow'>" {foreground-rgba rgba "yellow"}
        "<span foreground='black'>" {foreground-rgba rgba "black"}
        "<span foreground='blue'>" {foreground-rgba rgba "blue"}
        "<span foreground='cyan'>" {foreground-rgba rgba "cyan"}
        "<span foreground='gray'>" {foreground-rgba rgba "gray"}
        "<span foreground='green'>" {foreground-rgba rgba "green"}
        "<span foreground='magenta'>" {foreground-rgba rgba "magenta"}
        "<span foreground='orange'>" {foreground-rgba rgba "orange"}
        "<span foreground='red'>" {foreground-rgba rgba "red"}
        "<span foreground='white'>" {foreground-rgba rgba "white"}
        "<span foreground='yellow'>" {foreground-rgba rgba "yellow"}
        "<span background='black'>" {background-rgba rgba "black"}
        "<span background='blue'>" {background-rgba rgba "blue"}
        "<span background='cyan'>" {background-rgba rgba "cyan"}
        "<span background='gray'>" {background-rgba rgba "gray"}
        "<span background='green'>" {background-rgba rgba "green"}
        "<span background='magenta'>" {background-rgba rgba "magenta"}
        "<span background='orange'>" {background-rgba rgba "orange"}
        "<span background='red'>" {background-rgba rgba "red"}
        "<span background='white'>" {background-rgba rgba "white"}
        "<span background='yellow'>" {background-rgba rgba "yellow"}
        "<span size='xx-small'>" {scale double 0.57}
        "<span size='x-small'>" {scale double 0.64}
        "<span size='small'>" {scale double 0.83}
        "<span size='medium'>" {scale double 1.0}
        "<span size='large'>" {scale double 1.2}
        "<span size='x-large'>" {scale double 1.44}
        "<span size='xx-large'>" {scale double 1.73}
        "<span weight='light'>" {weight int 300}
        "<span weight='normal'>" {weight int 400}
        "<span weight='bold'>" {weight int 700}
        "<span weight='ultrabold'>" {weight int 800}
        "<span weight='heavy'>" {weight int 900}
        "<span stretch='ultracondensed'>" {stretch int 0}
        "<span stretch='extracondensed'>" {stretch int 1}
        "<span stretch='condensed'>" {stretch int 2}
        "<span stretch='semicondensed'>" {stretch int 3}
        "<span stretch='normal'>" {stretch int 4}
        "<span stretch='semiexpanded'>" {stretch int 5}
        "<span stretch='expanded'>" {stretch int 6}
        "<span stretch='extraexpanded'>" {stretch int 7}
        "<span stretch='ultraexpanded'>" {stretch int 8}
        "<span variant='normal'>" {variant int 0}
        "<span variant='smallcaps'>" {variant int 1}
        "<span underline='none'>" {underline int 0}
        "<span underline='single'>" {underline int 1}
        "<span underline='double'>" {underline int 2}
        "<span underline='low'>" {underline int 3}
        "<span underline='error' underline_color='red'>" {underline int 4 underline-rgba rgba "red"}
        "<span face='sans'>" {family string "sans"}
        "<span face='serif'>" {family string "serif"}
    }

}
// --- End of Module ---


-- Greek news texts (M25.4, SPEC-13 §5): exactly the keys of enUS.lua (tools/check_news.py refuses anything else).
-- Machine-translated (AI), needs review by a native speaker (SPEC-08 LOC-08): a correction is welcome in a pull request,
-- which then sets LANGUAGE_REVIEW to "reviewed". The names of the pages and options are the ones of this language's file in
-- the core (AzerothThreatwarden/Locales/); the fixed words are in docs/translations/glossary.md.
local _, News = ...
local ns = News.ns
if not ns then return end   -- refused by the core (Module.lua)

News.Register("elGR", {
	LANGUAGE_REVIEW = "machine",
}, function() return {
	-- The words of the window (SPEC-13 §5.1)
	NEWS_TITLE = "Νέα",
	NEWS_SUMMARY = "Σύνοψη",
	NEWS_SKIPPED = "Παραλειφθείσες εκδόσεις:",
	NEWS_OTHERS = "Άλλες εκδόσεις:",
	NEWS_OPEN = "Άνοιγμα της ρύθμισης",
	NEWS_TIP_CLOSE = "Κλείσιμο",
	NEWS_TIP_BACK = "Πίσω",
	NEWS_TIP_NEXT = "Επόμενο",
	NEWS_TIP_DONE = "Τέλος",

	-- 1.1.0
	N1_1_0_CASTBAR_T = "Μπορεί να διακοπεί το ξόρκι;",
	N1_1_0_CASTBAR_L = "Στις πινακίδες το λένε ένα χρώμα και ένα σύμβολο.",
	N1_1_0_CASTBAR_W = "Η μπάρα ξορκιού στις πινακίδες του Plateswarden το λέει με χρώμα και σύμβολο, αν το δείχνει το παιχνίδι. Δεν έχει δοκιμαστεί ακόμα στο παιχνίδι.",
	N1_1_0_CASTBAR_1 = "Μπλε, ένα χέρι: μπορεί να διακοπεί.",
	N1_1_0_CASTBAR_2 = "Κίτρινη, ένα χρονόμετρο: μπορεί, αλλά η ικανότητά σου δεν είναι έτοιμη.",
	N1_1_0_CASTBAR_3 = "Γκρι, μια κλειδαριά: δεν μπορεί. Μωβ, ένα ερωτηματικό: άγνωστο.",
	N1_1_0_COACHMAY_T = "Διακοπή; όταν κανείς δεν ξέρει",
	N1_1_0_COACHMAY_L = "Ο Coach δεν λέει πια ότι μπορείς όταν δεν είναι γνωστό.",
	N1_1_0_TOOLTIPS_T = "Tooltip στα χρώματα του θέματος",
	N1_1_0_TOOLTIPS_L = "Όλα τα tooltip του addon, και του κουμπιού στον μικρό χάρτη.",

	-- 1.0.0
	N1_0_0_V1_T = "Έκδοση 1.0.0: όλες οι λειτουργίες",
	N1_0_0_V1_L = "Κάθε λειτουργία είναι στο addon. Κάποιες δεν έχουν δοκιμαστεί ακόμη στο παιχνίδι.",
	N1_0_0_TIMETOPULL_T = "Χρόνος ως το pull, στο Dungeon Focus",
	N1_0_0_TIMETOPULL_L = "Πρόβλεψη: πότε ένα mob μπορεί να αλλάξει χέρια, ως 10 δ.",
	N1_0_0_PREAGGRO_T = "Μέτρηση εχθρών πριν από pull",
	N1_0_0_PREAGGRO_L = "Εικασία, κλειστό μέχρι να το ενεργοποιήσεις στο Dungeon Focus.",
	N1_0_0_COACHFLEE_T = "Σήμα: μπορεί να το σκάσει",
	N1_0_0_COACHFLEE_L = "Σιωπηλό προς το παρόν: περιμένει έναν έλεγχο στο παιχνίδι.",

	-- 0.24.0
	N0_24_0_NEWS_T = "Νέα μετά από μια ενημέρωση",
	N0_24_0_NEWS_L = "Εμφανίζονται μία φορά μετά την ενημέρωση, σε ήρεμη στιγμή.",
	N0_24_0_NEWS_W = "Μετά από μια ενημέρωση, ένα παράθυρο σου λέει τι άλλαξε. Ανοίγει μία φορά, ποτέ σε μάχη ή σε instance.",
	N0_24_0_NEWS_1 = "Διάβασε τη σύνοψη και πάτα ένα στοιχείο για περισσότερα.",
	N0_24_0_NEWS_2 = "Άνοιξέ το ξανά με το κουμπί Νέα στη σελίδα Πληροφορίες.",
	N0_24_0_NEWS_3 = "Απενεργοποίησέ το με τον διακόπτη του στη σελίδα Λειτουργίες.",
	N0_24_0_GROUPPLACE_T = "Απόσταση ομάδας: διάλεξε θέση",
	N0_24_0_GROUPPLACE_L = "Τώρα στη γραμμή πόρων· ή κάτω, ή πάνω δεξιά.",
	N0_24_0_PLATESCALE_T = "Ελεύθερο μέγεθος πινακίδων",
	N0_24_0_PLATESCALE_L = "Από το μισό ως το διπλάσιο, στην κάρτα Plateswarden.",
	N0_24_0_LEVELS_T = "Επίπεδα εχθρών με χρώμα όπως στο WoW",
	N0_24_0_LEVELS_L = "Γκρι, πράσινο, κίτρινο, πορτοκαλί, κόκκινο και πάνω μωβ.",

} end)

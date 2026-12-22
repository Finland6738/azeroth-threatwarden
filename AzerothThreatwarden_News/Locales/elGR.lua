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

	-- 0.23.1
	N0_23_1_TICKS_T = "Οι ενημερώσεις δουλεύουν ξανά",
	N0_23_1_TICKS_L = "Το Plateswarden, η εγγύτητα και οι καταγραφές ενημερώνονται ξανά.",
	N0_23_1_PLATES_T = "Plateswarden: σήμα και σημάδια",
	N0_23_1_PLATES_L = "Στρογγυλό σήμα, δίσκος πάνω από τις μπάρες, τα σημάδια raid επέστρεψαν.",
	N0_23_1_FONTS_T = "Οι γραμματοσειρές του addon",
	N0_23_1_FONTS_L = "Τώρα φορτώνουν: τα ονόματα σε κορεατικά και κινεζικά πρέπει να φαίνονται.",
	N0_23_1_LASTFIGHT_T = "Η τελευταία μάχη μένει",
	N0_23_1_LASTFIGHT_L = "Τα παράθυρα κρατούν τα δεδομένα της μέχρι να αρχίσει η επόμενη.",

} end)

-- Rows as version 1 of the tables stored them. Never edited once version 2 exists: the
-- migration tests start from this file.
INSERT INTO currency VALUES ('TND', '788', 3, 3, 3, 0, 'TND', 'Tunisian Dinar', 'dinar tunisien', 'دينار تونسي', 1, '2026-09-17', '49.0.0');
INSERT INTO currency VALUES ('EUR', '978', 2, 2, 2, 0, '€', 'Euro', 'euro', 'يورو', 1, '2026-09-17', '49.0.0');
INSERT INTO currency_format VALUES ('fr-TN', 'TND', 'DT', 'after', '#,##0.00 ¤', ',', ' ', NULL);
INSERT INTO parameter_value VALUES ('fr.warranty.legal_months', 'FR', '2016-03-18', NULL, '24', 'months', 'https://example.org/law', NULL, '2026-12-22');
INSERT INTO rule_pack VALUES ('FR', 1, '2026-01-01', NULL, 1);
INSERT INTO household (id, created_at, updated_at, deleted_at, name) VALUES ('0198c0de-0000-7000-8000-000000000001', 1766395800000, 1766395800000, NULL, 'Maison');
INSERT INTO member (household_id, id, created_at, updated_at, deleted_at, display_name, role, locale, home_currency, reporting_currency, digits_style, week_start, current_country) VALUES ('0198c0de-0000-7000-8000-000000000001', '0198c0de-0000-7000-8000-000000000002', 1766395800000, 1766395800001, NULL, 'Prudence', 'owner', 'fr-TN', 'TND', 'EUR', 'arabic_indic', 1, 'TN');
INSERT INTO setting VALUES ('privacy.hide_amounts', '1', 1766395800000);

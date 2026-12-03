-- Mg 11: Medallion. Ganti YOUR_PROJECT dengan Project ID BigQuery kamu (find-replace di semua file).
-- Pakai location yang sama untuk semua dataset (contoh: US).
CREATE SCHEMA IF NOT EXISTS `YOUR_PROJECT.bronze`  OPTIONS (location = 'US', description = 'Data mentah IRPD apotek');
CREATE SCHEMA IF NOT EXISTS `YOUR_PROJECT.silver`  OPTIONS (location = 'US', description = 'Data bersih, bertipe, deduplikasi');
CREATE SCHEMA IF NOT EXISTS `YOUR_PROJECT.gold`    OPTIONS (location = 'US', description = 'Agregasi bisnis, hasil ML, siap BI');
CREATE SCHEMA IF NOT EXISTS `YOUR_PROJECT.secure`  OPTIONS (location = 'US', description = 'View bermasking untuk staf non-privileged');

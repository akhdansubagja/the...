# Base Defense Indie (Godot 4) - v3 (Top-Down POV + Tombol Mulai)

Proyek Godot 4 dengan aset 2D bergaya top-down (sudut pandang dari atas) untuk senjata, pertahanan, dan Menara Kota, serta dipisahkan berdasarkan kategori di dalam folder `art/`.

## Cara Membuka di Godot 4
1. Ekstrak file ZIP ini.
2. Buka **Godot Engine 4** -> klik **Import** -> pilih file `project.godot` di dalam folder `base-defense-godot-v3/`.
3. Tekan **F5** untuk langsung menjalankan arena (gerakkan Player dengan **WASD / Panah**; monster akan muncul otomatis dari Goa menuju Menara Kota).

## Struktur Folder Aset (`art/`)
- `art/tower/`      — Menara Kota (`menara_kota.png` - POV atas)
- `art/senjata/`    — 8 aset senjata & turret POV atas (`menara_senjata`, `meriam_batu`, `mortar_logam`, `katapel`, `penembak_duri`, `tabung_tombak`, `tesla_kayu`, `pemutar_kapak`)
- `art/bertahan/`   — 8 aset obstacle pertahanan POV atas (`blok_metal`, `blok_berkarat`, `blokade_logam`, `duri_kayu`, `perangkap_batu`, `perangkap_logam`, `perangkap_berkarat`, `jebakan_emas`)
- `art/player/`     — Sprite karakter pemain (`player.png`)
- `art/monster/`    — Sprite monster musuh (`monster.png`)
- `art/map/`        — Peta polos dengan batas arena (`map_polos.png`)
- `art/lingkungan/` — Goa Spawn monster (`goa_spawn.png`)
- `art/item/`       — Koin loot drop (`koin.png`)
- `art/ui/`         — Elemen HUD & tombol menu (`tombol_toko`, `tab_blok`, `tab_senjata`, `tab_relik`, `bar_nyawa`, `tombol_mulai`, `tombol_hentikan`, `ikon_koin_hud`)

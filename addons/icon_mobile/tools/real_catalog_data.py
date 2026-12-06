"""Real phone catalog for the iCON store (India).

Launch prices are approximate Indian launch MRPs (INR). Buyback and refurbished prices are
ILLUSTRATIVE starting points - set your own commercial prices before going live.

Each entry:
  key, brand, name, wiki article, year, launch price, (os, processor, display, rear, front, battery),
  variants [(ram, storage, max buyback price)], refurb base price (lowest variant, Fair) or None,
  colours (must exist in icon_refurb colour attribute), repair tier (price multiplier)
"""

PHONES = [
    # ---------------- Apple ----------------
    ('iphone_16_pro_max', 'Apple', 'iPhone 16 Pro Max', 'iPhone 16 Pro', 2024, 144900,
     ('iOS 18', 'A18 Pro', '6.9" Super Retina XDR OLED, 120Hz ProMotion', '48 MP + 48 MP + 12 MP (5x telephoto)', '12 MP', '4685 mAh'),
     [('8 GB', '256 GB', 98000), ('8 GB', '512 GB', 108000), ('8 GB', '1 TB', 118000)], None, ['black', 'white', 'gold'], 2.0),
    ('iphone_16', 'Apple', 'iPhone 16', 'iPhone 16', 2024, 79900,
     ('iOS 18', 'A18', '6.1" Super Retina XDR OLED', '48 MP + 12 MP', '12 MP', '3561 mAh'),
     [('8 GB', '128 GB', 55000), ('8 GB', '256 GB', 61000), ('8 GB', '512 GB', 67000)], 62999, ['black', 'white', 'blue'], 1.6),
    ('iphone_15_pro_max', 'Apple', 'iPhone 15 Pro Max', 'iPhone 15 Pro', 2023, 159900,
     ('iOS 17', 'A17 Pro', '6.7" Super Retina XDR OLED, 120Hz ProMotion', '48 MP + 12 MP + 12 MP (5x telephoto)', '12 MP', '4441 mAh'),
     [('8 GB', '256 GB', 82000), ('8 GB', '512 GB', 90000), ('8 GB', '1 TB', 98000)], 94999, ['black', 'white', 'blue'], 1.9),
    ('iphone_15_pro', 'Apple', 'iPhone 15 Pro', 'iPhone 15 Pro', 2023, 134900,
     ('iOS 17', 'A17 Pro', '6.1" Super Retina XDR OLED, 120Hz ProMotion', '48 MP + 12 MP + 12 MP', '12 MP', '3274 mAh'),
     [('8 GB', '128 GB', 68000), ('8 GB', '256 GB', 74000), ('8 GB', '512 GB', 80000)], 79999, ['black', 'white', 'blue'], 1.8),
    ('iphone_15', 'Apple', 'iPhone 15', 'iPhone 15', 2023, 79900,
     ('iOS 17', 'A16 Bionic', '6.1" Super Retina XDR OLED', '48 MP + 12 MP', '12 MP', '3349 mAh'),
     [('6 GB', '128 GB', 47000), ('6 GB', '256 GB', 52000), ('6 GB', '512 GB', 57000)], 52999, ['black', 'blue', 'green'], 1.6),
    ('iphone_14_pro_max', 'Apple', 'iPhone 14 Pro Max', 'iPhone 14 Pro', 2022, 139900,
     ('iOS 16', 'A16 Bionic', '6.7" Super Retina XDR OLED, 120Hz ProMotion', '48 MP + 12 MP + 12 MP', '12 MP', '4323 mAh'),
     [('6 GB', '128 GB', 62000), ('6 GB', '256 GB', 67000), ('6 GB', '512 GB', 72000)], 69999, ['black', 'gold', 'purple'], 1.8),
    ('iphone_14_pro', 'Apple', 'iPhone 14 Pro', 'iPhone 14 Pro', 2022, 129900,
     ('iOS 16', 'A16 Bionic', '6.1" Super Retina XDR OLED, 120Hz ProMotion', '48 MP + 12 MP + 12 MP', '12 MP', '3200 mAh'),
     [('6 GB', '128 GB', 54000), ('6 GB', '256 GB', 59000)], 61999, ['black', 'gold', 'purple'], 1.7),
    ('iphone_14', 'Apple', 'iPhone 14', 'iPhone 14', 2022, 79900,
     ('iOS 16', 'A15 Bionic', '6.1" Super Retina XDR OLED', '12 MP + 12 MP', '12 MP', '3279 mAh'),
     [('6 GB', '128 GB', 38000), ('6 GB', '256 GB', 42000)], 42999, ['black', 'blue', 'purple'], 1.4),
    ('iphone_13_pro', 'Apple', 'iPhone 13 Pro', 'iPhone 13 Pro', 2021, 119900,
     ('iOS 15', 'A15 Bionic', '6.1" Super Retina XDR OLED, 120Hz ProMotion', '12 MP + 12 MP + 12 MP', '12 MP', '3095 mAh'),
     [('6 GB', '128 GB', 40000), ('6 GB', '256 GB', 44000)], 45999, ['silver', 'gold', 'blue'], 1.5),
    ('iphone_13', 'Apple', 'iPhone 13', 'iPhone 13', 2021, 79900,
     ('iOS 15', 'A15 Bionic', '6.1" Super Retina XDR OLED', '12 MP + 12 MP', '12 MP', '3240 mAh'),
     [('4 GB', '128 GB', 30000), ('4 GB', '256 GB', 34000)], 34999, ['black', 'blue', 'white'], 1.2),
    ('iphone_12', 'Apple', 'iPhone 12', 'iPhone 12', 2020, 79900,
     ('iOS 14', 'A14 Bionic', '6.1" Super Retina XDR OLED', '12 MP + 12 MP', '12 MP', '2815 mAh'),
     [('4 GB', '64 GB', 20000), ('4 GB', '128 GB', 23000)], 24999, ['black', 'white', 'purple'], 1.0),
    ('iphone_11', 'Apple', 'iPhone 11', 'iPhone 11', 2019, 64900,
     ('iOS 13', 'A13 Bionic', '6.1" Liquid Retina LCD', '12 MP + 12 MP', '12 MP', '3110 mAh'),
     [('4 GB', '64 GB', 14000), ('4 GB', '128 GB', 16000)], 17999, ['black', 'white', 'purple'], 0.9),
    ('iphone_se_2022', 'Apple', 'iPhone SE (2022)', 'iPhone SE (3rd generation)', 2022, 43900,
     ('iOS 15', 'A15 Bionic', '4.7" Retina HD LCD', '12 MP', '7 MP', '2018 mAh'),
     [('4 GB', '64 GB', 13000), ('4 GB', '128 GB', 15000)], 16999, ['black', 'white', 'red'], 0.8),

    # ---------------- Samsung ----------------
    ('galaxy_s24_ultra', 'Samsung', 'Galaxy S24 Ultra', 'Samsung Galaxy S24', 2024, 129999,
     ('Android 14, One UI 6.1', 'Snapdragon 8 Gen 3 for Galaxy', '6.8" QHD+ Dynamic AMOLED 2X, 120Hz', '200 MP + 50 MP + 12 MP + 10 MP', '12 MP', '5000 mAh'),
     [('12 GB', '256 GB', 72000), ('12 GB', '512 GB', 80000)], 82999, ['black', 'purple', 'silver'], 1.9),
    ('galaxy_s24', 'Samsung', 'Galaxy S24', 'Samsung Galaxy S24', 2024, 79999,
     ('Android 14, One UI 6.1', 'Exynos 2400', '6.2" FHD+ Dynamic AMOLED 2X, 120Hz', '50 MP + 12 MP + 10 MP', '12 MP', '4000 mAh'),
     [('8 GB', '256 GB', 46000), ('8 GB', '512 GB', 52000)], 52999, ['black', 'purple', 'gold'], 1.5),
    ('galaxy_s23_ultra', 'Samsung', 'Galaxy S23 Ultra', 'Samsung Galaxy S23', 2023, 124999,
     ('Android 13, One UI 5.1', 'Snapdragon 8 Gen 2 for Galaxy', '6.8" QHD+ Dynamic AMOLED 2X, 120Hz', '200 MP + 12 MP + 10 MP + 10 MP', '12 MP', '5000 mAh'),
     [('12 GB', '256 GB', 55000), ('12 GB', '512 GB', 62000)], 62999, ['black', 'green', 'purple'], 1.8),
    ('galaxy_s23', 'Samsung', 'Galaxy S23', 'Samsung Galaxy S23', 2023, 74999,
     ('Android 13, One UI 5.1', 'Snapdragon 8 Gen 2 for Galaxy', '6.1" FHD+ Dynamic AMOLED 2X, 120Hz', '50 MP + 12 MP + 10 MP', '12 MP', '3900 mAh'),
     [('8 GB', '128 GB', 30000), ('8 GB', '256 GB', 34000)], 34999, ['black', 'green', 'purple'], 1.3),
    ('galaxy_s22', 'Samsung', 'Galaxy S22', 'Samsung Galaxy S22', 2022, 72999,
     ('Android 12, One UI 4.1', 'Snapdragon 8 Gen 1', '6.1" FHD+ Dynamic AMOLED 2X, 120Hz', '50 MP + 12 MP + 10 MP', '10 MP', '3700 mAh'),
     [('8 GB', '128 GB', 20000), ('8 GB', '256 GB', 23000)], 24999, ['black', 'white', 'green'], 1.2),
    ('galaxy_z_fold5', 'Samsung', 'Galaxy Z Fold5', 'Samsung Galaxy Z Fold 5', 2023, 154999,
     ('Android 13, One UI 5.1.1', 'Snapdragon 8 Gen 2 for Galaxy', '7.6" foldable Dynamic AMOLED 2X + 6.2" cover', '50 MP + 12 MP + 10 MP', '10 MP + 4 MP', '4400 mAh'),
     [('12 GB', '256 GB', 62000), ('12 GB', '512 GB', 68000)], 72999, ['black', 'blue', 'silver'], 2.4),
    ('galaxy_z_flip5', 'Samsung', 'Galaxy Z Flip5', 'Samsung Galaxy Z Flip 5', 2023, 99999,
     ('Android 13, One UI 5.1.1', 'Snapdragon 8 Gen 2 for Galaxy', '6.7" foldable Dynamic AMOLED 2X + 3.4" cover', '12 MP + 12 MP', '10 MP', '3700 mAh'),
     [('8 GB', '256 GB', 38000), ('8 GB', '512 GB', 42000)], 44999, ['purple', 'green', 'black'], 2.0),
    ('galaxy_a55', 'Samsung', 'Galaxy A55 5G', 'Samsung Galaxy A55 5G', 2024, 39999,
     ('Android 14, One UI 6.1', 'Exynos 1480', '6.6" FHD+ Super AMOLED, 120Hz', '50 MP + 12 MP + 5 MP', '32 MP', '5000 mAh'),
     [('8 GB', '128 GB', 17000), ('8 GB', '256 GB', 19000)], 21999, ['blue', 'black', 'purple'], 0.65),
    ('galaxy_a54', 'Samsung', 'Galaxy A54 5G', 'Samsung Galaxy A54 5G', 2023, 38999,
     ('Android 13, One UI 5.1', 'Exynos 1380', '6.4" FHD+ Super AMOLED, 120Hz', '50 MP + 12 MP + 5 MP', '32 MP', '5000 mAh'),
     [('8 GB', '128 GB', 14000), ('8 GB', '256 GB', 16000)], 17999, ['black', 'green', 'purple'], 0.6),
    ('galaxy_m34', 'Samsung', 'Galaxy M34 5G', 'Samsung Galaxy M34 5G', 2023, 18999,
     ('Android 13, One UI 5.1', 'Exynos 1280', '6.5" FHD+ Super AMOLED, 120Hz', '50 MP + 8 MP + 2 MP', '13 MP', '6000 mAh'),
     [('6 GB', '128 GB', 6500), ('8 GB', '128 GB', 7500)], None, ['blue', 'green', 'silver'], 0.4),

    # ---------------- OnePlus ----------------
    ('oneplus_12', 'OnePlus', 'OnePlus 12', 'OnePlus 12', 2024, 64999,
     ('Android 14, OxygenOS 14', 'Snapdragon 8 Gen 3', '6.82" QHD+ LTPO AMOLED, 120Hz', '50 MP + 64 MP (3x) + 48 MP', '32 MP', '5400 mAh, 80W'),
     [('12 GB', '256 GB', 38000), ('16 GB', '512 GB', 44000)], 44999, ['black', 'green'], 1.1),
    ('oneplus_12r', 'OnePlus', 'OnePlus 12R', 'OnePlus 12R', 2024, 39999,
     ('Android 14, OxygenOS 14', 'Snapdragon 8 Gen 2', '6.78" LTPO AMOLED, 120Hz', '50 MP + 8 MP + 2 MP', '16 MP', '5500 mAh, 100W'),
     [('8 GB', '128 GB', 20000), ('16 GB', '256 GB', 24000)], 24999, ['blue', 'silver'], 0.8),
    ('oneplus_11', 'OnePlus', 'OnePlus 11', 'OnePlus 11', 2023, 56999,
     ('Android 13, OxygenOS 13', 'Snapdragon 8 Gen 2', '6.7" QHD+ LTPO AMOLED, 120Hz', '50 MP + 48 MP + 32 MP', '16 MP', '5000 mAh, 100W'),
     [('8 GB', '128 GB', 24000), ('16 GB', '256 GB', 28000)], 29999, ['black', 'green'], 0.9),
    ('oneplus_nord_4', 'OnePlus', 'Nord 4', 'OnePlus Nord 4', 2024, 29999,
     ('Android 14, OxygenOS 14.1', 'Snapdragon 7+ Gen 3', '6.74" AMOLED, 120Hz', '50 MP + 8 MP', '16 MP', '5500 mAh, 100W'),
     [('8 GB', '128 GB', 14000), ('12 GB', '256 GB', 16500)], None, ['silver', 'green', 'black'], 0.5),
    ('nord_ce3', 'OnePlus', 'Nord CE 3 5G', 'OnePlus Nord CE 3', 2023, 26999,
     ('Android 13, OxygenOS 13.1', 'Snapdragon 782G', '6.7" AMOLED, 120Hz', '50 MP + 8 MP + 2 MP', '16 MP', '5000 mAh, 80W'),
     [('8 GB', '128 GB', 9500), ('12 GB', '256 GB', 11500)], None, ['black', 'blue'], 0.45),

    # ---------------- Google ----------------
    ('pixel_9_pro', 'Google', 'Pixel 9 Pro', 'Pixel 9', 2024, 109999,
     ('Android 14', 'Google Tensor G4', '6.3" Super Actua LTPO OLED, 120Hz', '50 MP + 48 MP + 48 MP (5x)', '42 MP', '4700 mAh'),
     [('16 GB', '256 GB', 62000)], None, ['black', 'white', 'green'], 1.6),
    ('pixel_8_pro', 'Google', 'Pixel 8 Pro', 'Pixel 8', 2023, 106999,
     ('Android 14', 'Google Tensor G3', '6.7" Super Actua LTPO OLED, 120Hz', '50 MP + 48 MP + 48 MP (5x)', '10.5 MP', '5050 mAh'),
     [('12 GB', '128 GB', 42000)], 46999, ['black', 'blue', 'white'], 1.5),
    ('pixel_8', 'Google', 'Pixel 8', 'Pixel 8', 2023, 75999,
     ('Android 14', 'Google Tensor G3', '6.2" Actua OLED, 120Hz', '50 MP + 12 MP', '10.5 MP', '4575 mAh'),
     [('8 GB', '128 GB', 34000), ('8 GB', '256 GB', 38000)], 39999, ['black', 'white'], 1.2),
    ('pixel_7a', 'Google', 'Pixel 7a', 'Pixel 7a', 2023, 43999,
     ('Android 13', 'Google Tensor G2', '6.1" OLED, 90Hz', '64 MP + 13 MP', '13 MP', '4385 mAh'),
     [('8 GB', '128 GB', 16000)], 18999, ['black', 'white', 'blue'], 0.8),

    # ---------------- Xiaomi / Redmi ----------------
    ('xiaomi_14', 'Xiaomi', 'Xiaomi 14', 'Xiaomi 14', 2024, 69999,
     ('Android 14, HyperOS', 'Snapdragon 8 Gen 3', '6.36" LTPO AMOLED, 120Hz', '50 MP + 50 MP + 50 MP (Leica)', '32 MP', '4610 mAh, 90W'),
     [('12 GB', '512 GB', 36000)], 39999, ['black', 'white', 'green'], 1.1),
    ('redmi_note_13_pro', 'Xiaomi', 'Redmi Note 13 Pro 5G', 'Redmi Note 13', 2024, 25999,
     ('Android 13, MIUI 14', 'Snapdragon 7s Gen 2', '6.67" 1.5K AMOLED, 120Hz', '200 MP + 8 MP + 2 MP', '16 MP', '5100 mAh, 67W'),
     [('8 GB', '128 GB', 10500), ('8 GB', '256 GB', 12000)], 15999, ['black', 'purple'], 0.4),

    # ---------------- Vivo ----------------
    ('vivo_x100_pro', 'Vivo', 'X100 Pro', 'Vivo X100', 2024, 89999,
     ('Android 14, Funtouch OS 14', 'MediaTek Dimensity 9300', '6.78" LTPO AMOLED, 120Hz', '50 MP + 50 MP + 50 MP (ZEISS)', '32 MP', '5400 mAh, 100W'),
     [('16 GB', '512 GB', 45000)], None, ['black', 'blue'], 1.3),
    ('vivo_v29', 'Vivo', 'V29 5G', 'Vivo V29', 2023, 32999,
     ('Android 13, Funtouch OS 13', 'Snapdragon 778G', '6.78" AMOLED, 120Hz', '50 MP + 8 MP + 2 MP', '50 MP', '4600 mAh'),
     [('8 GB', '128 GB', 12000), ('12 GB', '256 GB', 14500)], None, ['black', 'red', 'purple'], 0.55),

    # ---------------- Nothing ----------------
    ('nothing_phone_2', 'Nothing', 'Phone (2)', 'Nothing Phone (2)', 2023, 44999,
     ('Android 13, Nothing OS 2.0', 'Snapdragon 8+ Gen 1', '6.7" LTPO OLED, 120Hz', '50 MP + 50 MP', '32 MP', '4700 mAh'),
     [('8 GB', '128 GB', 18000), ('12 GB', '256 GB', 21000)], 22999, ['white', 'black'], 0.8),
    ('nothing_phone_1', 'Nothing', 'Phone (1)', 'Nothing Phone (1)', 2022, 32999,
     ('Android 12, Nothing OS', 'Snapdragon 778G+', '6.55" OLED, 120Hz', '50 MP + 50 MP', '16 MP', '4500 mAh'),
     [('8 GB', '128 GB', 10000), ('8 GB', '256 GB', 11500)], 12999, ['white', 'black'], 0.6),

    # ---------------- Motorola ----------------
    ('moto_edge_50_pro', 'Motorola', 'Edge 50 Pro', 'Motorola Edge 50 Pro', 2024, 31999,
     ('Android 14', 'Snapdragon 7 Gen 3', '6.7" pOLED, 144Hz', '50 MP + 13 MP + 10 MP', '50 MP', '4500 mAh, 125W'),
     [('8 GB', '256 GB', 13500), ('12 GB', '256 GB', 15000)], None, ['black', 'purple'], 0.5),
]

# Base repair prices (tier 1.0) in INR, scaled by the phone's repair tier.
REPAIR_BASE = {
    'screen': 14000, 'battery': 4500, 'back_panel': 6000, 'charging_port': 2500, 'back_camera': 7000,
    'front_camera': 4000, 'speaker': 2000, 'mic': 1800, 'water': 1500, 'software': 800, 'buttons': 1500,
}
FLAT_REPAIRS = ('water', 'software')

# iCON Store: new UI pack

Everything needed to bring the new design into the app.

## Use it in this order

1. **Commit your work first.** The project has 287 uncommitted changes on the `Redhun` branch. Commit them, then make a new branch.
2. **Run `1-PROMPT-ODOO.md`** in your coding tool, from the project folder. The app needs the new fields first.
3. **Check and publish** the two draft home layouts in Home Studio.
4. **Run `2-PROMPT-FLUTTER.md`.** It works in five steps and stops after each one so you can look.

The app keeps working if you run them in the other order. New parts stay hidden until the backend sends them.

## What is inside

| Folder or file | What it is for |
|---|---|
| `1-PROMPT-ODOO.md` | Prompt for the backend |
| `2-PROMPT-FLUTTER.md` | Prompt for the app |
| `DESIGN-SPEC.md` | Sizes, colours and rules for every screen. Both prompts use it |
| `reference/` | Pictures of the finished screens |
| `assets-flutter/lottie/` | 8 soft card lights and 3 header icon animations |
| `assets-flutter/fonts/` | Instrument Sans, the heading font |
| `assets-flutter/icons/` | 25 line icons (SVG) |
| `assets-odoo/hero/` | 6 hero banner images |
| `assets-odoo/tiles/` | Camera, Battery, Gaming, 50+ checks and Sell pictures |
| `assets-odoo/categories/` | Phone cutouts for Shop by Category |
| `assets-odoo/products/` | Example of a product photo with a transparent background |
| `assets-odoo/logos/` | Temporary Nothing logo |

## Before you go live

- **Buyback prices, check these first.** Your catalogue file (`tools/real_catalog_data.py`) says its buyback prices are only samples, to be replaced with your own. The Exchange screen promises them: "Get up to ₹1,18,000" for an iPhone 16 Pro Max. The Odoo prompt lists every price that is still a sample.
- **Phone photos.** The category cutouts and the iPhone 11 sample were cut from your own screenshots, so they are small. Replace them with original photos.
- **Photo rights.** The catalogue photos in your project were imported from GSMArena. Make sure you are allowed to use them in a shop.
- **Nothing logo.** The file in your project is cropped at the edges. Get the official one.
- **Prices.** ₹XX,XXX in the pictures marks a price the design did not have. The app must always show real prices.
- **Not designed yet:** Condition, Quote, Pickup, Marketplace, Repair, Cart and Account. The prompts leave those layouts alone. The shared header, fonts and back button will still change on some of them.

## Licences

Instrument Sans: SIL Open Font License. Icons: Lucide, ISC License. Both allow commercial use, and both licence files are included.

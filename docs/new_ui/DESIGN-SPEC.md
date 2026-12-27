# iCON Store design spec

Sizes are logical pixels on a 412 wide phone. Pictures are in `reference/`. Where a picture and this file disagree, this file wins.

## 1. Rules

- Calm and simple. One accent colour. No busy decoration.
- **Motion:** the only looping effect is one soft light behind a phone. No rings, ribbons, coins, scanners or floating shapes.
- No looping animation when the phone asks for reduced motion.
- Sentence case. No all-caps labels.
- Never invent a price, discount, stock level, count or warranty. If the server does not send it, do not draw it.
- Tap areas at least 48 x 48, even when the drawing is smaller.
- Text contrast at least 4.5:1.

## 2. Colour

The app already has this palette: `AppPalette.midnightNavyTangerineLight`. Reuse its values. Do not add near-copies of colours it already has.

| Use | Design value | Existing role |
|---|---|---|
| Navy blocks, top of gradient | #17294D | `surfaceInverse` / `headerGround` (#16284C) |
| Navy blocks, bottom of gradient | #0B1430 | **New role** `inverseGroundEnd` |
| Main button, selected chip | #17294D | `actionPrimary` |
| Text | #0E1730 | `textPrimary` |
| Quiet text | #56617A | `textTertiary` |
| Quiet text on a tint | #465069 | `textSecondary` |
| Quiet text on navy | #C3CCDF | `textOnInverseMuted` (lighten to #C3CCDF) |
| Orange ring, tab line, progress | #F5651D | `accentSoft` (graphics only, never text on white) |
| Orange text | #B9430A | `accent` |
| Page | #FFFFFF | `pageGround` (change to white) |
| Tile and field fill | #F1F4FA | `surfaceMuted` |
| Hairline | #DDE3ED | `borderHairline` |
| Savings text / pill | #1C6B4F / #E4F1EC | `success` / `successWash` |
| Sold-out note | #7A3410 on #FDF0E7 | `accent` on `accentWash` |

Phone card tints come from the server as `card_tint`: orange #FBE8DB, lilac #E4E7F6, green #DFEDE2, coral #FBE3DC, mint #DDF0EE. With no tint, use `surfaceMuted`.

## 3. Type

- **Headings:** Instrument Sans 600. **Everything else, including every price:** Inter. Instrument Sans has no ₹ sign, so never use it for prices.

| Role | Size / line | Notes |
|---|---|---|
| Product name (page) | 32 / 38 | spacing -0.8 |
| Hero title | 28 / 32 | one line, ellipsis |
| Flow title | 26 / 32 | exchange screens |
| 50+ checks title | 26 / 31 | |
| Home section title | 22 / 28 | |
| Section title inside a page | 20 / 26 | product and exchange |
| Card title | 17 / 22 | category tiles |
| Product name on a card | 15 / 20 | |
| Body | 14 / 20 | Inter 400 |
| Small | 12 / 16 or 13 / 18 | Inter 400 or 500 |

## 4. Shape and space

Side gutter 20. Gap between home sections 36. Gap between cards 12. Tiles radius 20. White sheet over navy radius 28, overlapping by 28. Hero card radius 26. Buttons 44 high (52 in the sticky bar), fully rounded. No shadows, except under the hero card and the product photo.

`AppSpacing.page` is 16 today. Change it to 20 so every screen moves together.

## 5. Home (`01-home-top`, `02-home-full`, `02b-home-renewed-full`)

**Masthead**, 740 high, background #0B1430. From the back:
1. The current hero image, blurred about 44 and scaled up, so the header takes its colour. It cross-fades in 900 ms when the slide changes.
2. A dark gradient over it, #070C1C at these strengths: 90% at the top, 91% at 26%, 84% at 36%, 50% at 47%, 46% at 66%, 74% at 79%, 90% at the bottom. The dark top keeps the tabs and search readable. The lighter middle keeps the glow round the hero card.
3. The content below.

| Row | Height | Details |
|---|---|---|
| Status bar | real inset (40 in the pictures) | light icons |
| Folder tabs | 46 | Store, Marketplace, Repair. Three equal tabs, icon 18, text 14/600. The open tab is a folder shape joined to the panel below |
| Logo row | 56 | iCON logo 25 high, then STORE in Inter 300, 15, wide spacing. Right: bell and bag, 24 icons, no circles |
| Condition tabs | 48 | Brand New, iCON Renewed. 17/600, orange 2 high line under the chosen one |
| Search | 48 | Fully rounded, fill #050918 at 34%, white 16% border. Search, hint, mic, filters |

Folder shape for the first tab, in a 412 x 230 box: `M0 46H6Q20 46 20 32V18Q20 0 38 0H126Q144 0 144 18V32Q144 46 158 46H412V202Q412 230 384 230H28Q0 230 0 202Z`. The second and third tabs are the same shape moved right by 124 and 248. Fill: white from 17% at the top to 5% at the bottom. Border: white from 60% to 8%. Work out the numbers from the real width, do not hard-code 412.

**Hero:** cards 230 x 276, radius 26, 236 apart, neighbours at 90% size and 55% strength. The current card sits in the centre. Below it: title, one line of text, and a white button. Progress dashes are at the bottom right. It moves every 5 seconds, stops while touched and stops for reduced motion. **There is no pause button.** Loading: shimmer. Missing image: a navy card with the logo.

**White sheet**, radius 28, then the sections:

| Section | Brand New order | iCON Renewed order | Look |
|---|---|---|---|
| Trust strip | 6 | 1 | 4 columns, icon 24, two lines of 12/16 |
| Shop by Brand | 1 | 2 | Row of 64 circles with a logo and a hairline. Header link "View all". No names shown |
| Just Landed / Newly Renewed | 2 | 3 | Cards 164 wide, image panel 164 x 190, then name, storage and colour, price. Heart top right |
| Shop by Category | 3 | 5 | Two tiles 238 high, then three tiles 166 high. Text top left, phone below |
| Shop by Budget | 4 | 6 | Four steps, 92, 112, 132 and 152 high, light to navy |
| Find Your Kind of Phone | 5 | 7 | One tall tile (260) and two short (124). Full picture, text top left |
| 50+ checks | 7 | 4 | Navy block, phone with 4 points, 4 tabs, one sentence, button |
| More from iCON | 8 | 8 | Sell card 172 high, then Repair and Market tiles |

The pictures show Google with an orange ring in Shop by Brand. In the app **no brand starts selected**. The ring shows only while a brand is being tapped.

There is **no Marketplace shelf** on the home page.

**50+ checks:** picture 260 x 299. Points as a share of the picture: Cameras 22% / 14%, Screen 65% / 54%, Battery 23% / 65%, Buttons 88% / 35%. Tapping a point or a tab selects the same thing.

**While scrolling:** the condition tabs and search stay pinned on solid navy. The folder tabs and logo slide away. This is how the app works today; keep it.

## 6. Product page (`03-product-sold-out`, `04-product-in-stock-full`)

- **Stage:** 500 high, navy gradient, soft glow behind the phone. Photo area 222 x 315, centred.
  - Transparent photo: it floats on the navy with a soft shadow.
  - Normal photo with a white background: put it in a white card, radius 26, like the hero. **Never show a white box on navy.**
- **Top bar:** back, share, heart, bag. Clear over the stage, solid navy with the phone name after scrolling past it.
- "Shown in White" under the photo when the chosen colour has no photo.
- **White sheet:** condition, name, choice ("64 GB, Black", plus "Sold out"), price, old price, "72% off" pill.
- **Storage and other options:** two columns, 72 high, radius 20. Chosen: white with a 2 wide orange ring. Others: grey tile.
- **Colour:** 44 circles with the name under them. Chosen: white gap and orange ring. Sold out: diagonal line.
- **Sold-out note** under the options.
- **Exchange card:** navy, 152 high, soft warm glow, phone on the right.
- **Highlights:** four tiles, 132 high, icon, label, value, detail. Then "All specifications", which opens in place.
- **Trust strip:** three items. **More phones to look at:** cards 146 wide.
- **Sticky bar:** 88 high. Price and saving on the left, button 204 x 52 on the right.

| State | Button |
|---|---|
| In stock | Add to bag |
| Already in the bag | Go to bag (2) |
| Sold out | Notify me |
| Asked to be told | We'll tell you (green, tap to cancel) |

## 7. Exchange and Sell (`05-exchange-1-brand`, `06-exchange-2-model`)

- **Navy header:** "Step 1 of 4", title, four progress lines. Done: white. Current: orange. Next: white 20%. The white sheet overlaps it.
- **Step 1:** search field (52, grey fill), Popular right now (cards 252 x 84 with photo, name and "Get up to"), brands in **4 columns** (tiles 96 high), How it works as a simple list.
- **Step 2:** search, series chips (44), then rows 96 high with a photo tile 64 x 76, name, "Get up to ₹1,18,000" and an arrow. Hairlines between rows, no box round the list.

## 8. Soft light (Lottie)

| File | Used for | `glow` value |
|---|---|---|
| `soft_orange` | card, orange tint | `orange` |
| `soft_lilac` | card, lilac tint | `lilac` |
| `soft_green` | card, green tint | `green` |
| `soft_coral` | card, coral tint | `coral` |
| `soft_mint` | card, mint tint | `mint` |
| `soft_warm_dark` | Sell and Exchange cards | app only |
| `soft_teal_dark` | 50+ checks | app only |
| `soft_blue_dark` | product stage | app only |

They are 10 second loops, 2 to 3 KB each. They sit behind the phone, fill the card, and never sit over text. `icon_bell`, `icon_bag` and `icon_mic` play once when tapped. The normal icon must always stay visible underneath.

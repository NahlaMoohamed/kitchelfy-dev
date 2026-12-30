# Kitchelf: Business Requirements Document

Draft 1.0 · 29 December 2026 · “Kitchelf” is a working name

## 1. Overview

Kitchelf is a shared kitchen assistant for a household. It records what food is at home, where it is and when it expires, what it cost and where it was bought, and suggests recipes from what is available.

**Goals**

- Use food before it expires.
- Know what is at home and where it is.
- Track grocery spending by month and store.
- Keep saved and personal recipes in one place.

**Users**

| Role | Can do |
| --- | --- |
| Owner | Everything a member can, plus invite and remove members |
| Member | Add and edit pantry items, locations, purchases and recipes; leave the household |

## 2. Scope and phases

| Phase | Contents |
| --- | --- |
| 1. Pantry | Login, household, invites, locations, items, expiry, search, purchase price, date and store, light and dark, English and Arabic |
| 2. Recipes | Own recipes, steps, photos, favorites, suggestions, cooking view, spending screen |
| 3. Capture | Receipt and photo scanning, saving recipes shared from Instagram and YouTube |
| 4. Later | Order imports, store publishing |

Even where a feature comes later, the database is designed for it from the start.

## 3. Functional requirements

### 3.1 Account and household

- A1. Sign up and log in by email.
- A2. Create a household or join one with an invite code.
- A3. Invite codes are random, single-use and expire after 7 days.
- A4. Only the owner invites or removes members. Members can leave.
- A5. Profile, language, appearance, sign out and delete account.
- A6. Deleting an account never deletes a household that others still use. An owner must hand over ownership first.

### 3.2 Pantry

- P1. Each item has a name, quantity, unit, category, location and expiry date.
- P2. Locations are editable per household (fridge door, freezer, top shelf).
- P3. List sorted by expiry, with search and location filter.
- P4. Expired and soon-to-expire items are highlighted.
- P5. One tap marks an item used up or thrown away. Its purchase history stays.
- P6. Add items manually.

### 3.3 Purchases and spending

- S1. Record price (AED), store and purchase date.
- S2. Spending screen shows the monthly total and a breakdown by store.
- S3. Totals include items already used up.

### 3.4 Capture and imports (later phases)

- C1. Scan receipts and product photos. The user checks and confirms before anything is saved.
- C2. Expiry dates are often missing from receipts, so the user can fill or correct them.
- C3. Card details, names and addresses are removed or cropped before sending images to an AI service.
- C4. Order imports start with screenshots or forwarded email receipts. We know of no open way to read order history from delivery apps.

### 3.5 Recipes

- R1. Tabs: Suggested, All (with search) and Favorites.
- R2. Favorites are per user.
- R3. A recipe has a title, result photo, time, servings, ingredients, steps and an optional video link.
- R4. Ingredients are entered one row each: unit dropdown, quantity, name.
- R5. Units: g, kg, ml, l, cup, tbsp, tsp, piece, pack, to taste. “To taste” needs no quantity. The quantity field accepts decimals.
- R6. Steps are separate and can be added, edited, deleted and reordered.
- R7. Step-by-step cooking view, with optional timers.
- R8. Saved video recipes keep the source link and open it on Instagram or YouTube.
- R9. Videos are saved with the phone’s Share button. The user may need to paste the caption or add ingredients by hand. Saved posts and Watch Later are not read automatically.

### 3.6 Suggestions

- G1. Rank by pantry match, then by use of expiring items.
- G2. Ignore expired items.
- G3. Show missing or insufficient ingredients.
- G4. Convert only between compatible units. Do not guess cup-to-gram conversions.

## 4. Screens and design

The designs are here: [Kitchelf logo and app screens](https://claude.ai/artifact/XixfM1qBzqibGQqCz67jQT)

| Screen | Contents |
| --- | --- |
| Home | Use soon, cook tonight, this month’s spending, add item, account icon |
| Pantry | Search, location filter, items by expiry |
| Add item | Name, quantity, price, store, purchase and expiry dates, location |
| Recipes: Suggested | Pantry matches, missing items, hearts, new recipe |
| Recipes: All | Search and full list |
| Recipe | Photo, video link, ingredients, steps |
| New recipe | Photo, title, link, ingredient rows, numbered steps |
| Spending | Monthly total and stores |
| Account | Profile, members, invite, code, language, appearance, sign out, delete |

**Navigation:** bottom bar with Home, Pantry, Recipes and Spending. Account opens from Home. Other screens use a back button.

**Style:** simple and elegant, warm neutrals, DM Sans.

| Color | Light | Dark |
| --- | --- | --- |
| Background | #F5F3EF | #1C1B19 |
| Card | #FFFFFF | #272522 |
| Text | #2B2A27 | #F2EFE9 |
| Accent (sage) | #56604F | #A9B59F |
| Warning | #94492A | #E39A78 |

**Logo:** the current mark is an arched cupboard with shelves. Three alternatives are on the canvas (elf-hat jar, leaf K, shelf circle). No choice has been made.

**Still to design:** login and onboarding, Favorites tab, scanning and confirmation, cooking view, location management, empty and error states, Arabic right-to-left screens, back buttons, and a unit dropdown on Add item.

## 5. Non-functional requirements

- Mobile-friendly installable web app (PWA).
- Light and dark mode: follow the device, with a System, Light or Dark option.
- English and Arabic, with a mirrored right-to-left layout. User-typed content is not translated.
- Row-level security on every table, tested so one household cannot see another’s data.
- Secret and AI keys stay on the server.
- Touch targets of at least 44 px and readable contrast.
- Regular data export as a backup.

## 6. Technology and cost

| Part | Choice |
| --- | --- |
| App | React, TypeScript, Vite |
| Database, login, photos | Supabase (project created) |
| Hosting | Cloudflare Pages or Vercel |
| AI scanning and recipes | Gemini API free tier for family use; paid tier before public release |
| Build tool | Claude Code |

- Family use can run on free tiers, apart from the Claude subscription. Free Supabase projects pause after 7 days without activity.
- Publishing: Google Play $25 once, Apple $99 a year, Supabase Pro about $25 a month, plus AI usage.
- Store release needs wrapping (for example Capacitor), a privacy policy, account deletion and, for a new personal Google account, 12 testers for 14 days.

## 7. Risks and open items

| Item | Action |
| --- | --- |
| Name: Kitchelf is a US trademark for kitchen utensils, you saw a similar app marked coming soon, and a “kitchen elf” pantry app exists | Choose and check a new name before release |
| Updating the pantry feels like a chore | Keep adding and removing very quick; test with the family |
| Work laptop blocks Claude Code | Build on a personal computer; do not bypass security software |
| AI misreads receipts | Always require confirmation |
| Free AI tier may use submitted data | Strip personal details; move to paid tier for public users |

## 8. Acceptance criteria for version 1

- Two family members see the same pantry on their own phones.
- A user from another household cannot read or change it.
- Items can be added, edited, searched, filtered and marked used or wasted.
- Expiring and expired items are clearly marked.
- Purchase history remains after an item is used up.
- The app works in light, dark, English and Arabic.

## 9. Database design

Quantities and units are stored separately. A purchase line records what was bought; a pantry item records what is still at home. Every household record carries or inherits a household ID, and linked records must belong to the same household.

### 9.1 Entity relationship diagram

```mermaid
erDiagram
  PROFILES ||--o{ HOUSEHOLD_MEMBERS : joins
  HOUSEHOLDS ||--|{ HOUSEHOLD_MEMBERS : has
  HOUSEHOLDS ||--o{ INVITES : issues
  HOUSEHOLDS ||--o{ LOCATIONS : defines
  HOUSEHOLDS ||--o{ STORES : uses
  HOUSEHOLDS ||--o{ PRODUCTS : catalogs
  HOUSEHOLDS ||--o{ PURCHASES : records
  STORES |o--o{ PURCHASES : supplies
  PURCHASES ||--|{ PURCHASE_LINES : contains
  PRODUCTS ||--o{ PURCHASE_LINES : bought_as
  PRODUCTS ||--o{ PANTRY_ITEMS : stocked_as
  PURCHASE_LINES |o--o{ PANTRY_ITEMS : creates
  LOCATIONS |o--o{ PANTRY_ITEMS : holds
  HOUSEHOLDS ||--o{ PANTRY_ITEMS : owns
  HOUSEHOLDS ||--o{ RECIPES : owns
  RECIPES ||--|{ RECIPE_INGREDIENTS : needs
  RECIPES ||--o{ RECIPE_STEPS : has
  PRODUCTS |o--o{ RECIPE_INGREDIENTS : matches
  RECIPES ||--o{ RECIPE_FAVORITES : marked
  PROFILES ||--o{ RECIPE_FAVORITES : saves

  PROFILES {
    uuid id PK
    text display_name
    text language
    text theme
  }
  HOUSEHOLDS {
    uuid id PK
    text name
    timestamptz created_at
  }
  HOUSEHOLD_MEMBERS {
    uuid household_id PK, FK
    uuid user_id PK, FK
    text role
  }
  INVITES {
    uuid id PK
    uuid household_id FK
    text code_hash UK
    uuid created_by FK
    timestamptz expires_at
    timestamptz used_at
  }
  LOCATIONS {
    uuid id PK
    uuid household_id FK
    text name
  }
  STORES {
    uuid id PK
    uuid household_id FK
    text name
  }
  PRODUCTS {
    uuid id PK
    uuid household_id FK
    text name
    text category
  }
  PURCHASES {
    uuid id PK
    uuid household_id FK
    uuid store_id FK
    date purchased_on
    text source
    text receipt_path
  }
  PURCHASE_LINES {
    uuid id PK
    uuid purchase_id FK
    uuid product_id FK
    numeric quantity
    text unit
    numeric price_aed
  }
  PANTRY_ITEMS {
    uuid id PK
    uuid household_id FK
    uuid product_id FK
    uuid purchase_line_id FK
    uuid location_id FK
    numeric quantity
    text unit
    date expiry_date
    text status
    timestamptz closed_at
  }
  RECIPES {
    uuid id PK
    uuid household_id FK
    uuid created_by FK
    text title
    text photo_path
    text source_platform
    text source_url
    int time_minutes
    int servings
  }
  RECIPE_INGREDIENTS {
    uuid id PK
    uuid recipe_id FK
    uuid product_id FK
    text name
    numeric quantity
    text unit
    int position
  }
  RECIPE_STEPS {
    uuid id PK
    uuid recipe_id FK
    int step_no
    text instruction
    int timer_seconds
  }
  RECIPE_FAVORITES {
    uuid user_id PK, FK
    uuid recipe_id PK, FK
  }
```

### 9.2 Data rules

| Area | Rule |
| --- | --- |
| IDs | `profiles.id` is the Supabase Auth user ID |
| Required fields | Store, location, purchase line, product match, photo, video link, expiry date and price may be empty |
| Units | One fixed list for pantry items, purchases and ingredients |
| Quantities | Greater than zero; ingredient quantity is empty for “to taste” |
| Item status | active, used or wasted; `closed_at` is set when it leaves active |
| Purchase source | manual, receipt, photo or order |
| Roles | owner or member; every household keeps at least one owner |
| Uniqueness | One favorite per user and recipe; step numbers unique per recipe |
| Access | Members see only their household; favorites are private to each user |
| Deletion | Used items are closed, not deleted, so spending history stays |
| Photos | Stored in private Supabase storage, readable only by the household |
| Migrations | Every schema change is a migration file in the project |

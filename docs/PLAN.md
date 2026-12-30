# Phase 1 plan

This plan covers Phase 1 of [BRD.md](BRD.md). Nahla approved it on 30 December 2026, with every default below.

## Questions

The defaults were approved.

| # | Question | Default |
| --- | --- | --- |
| 1 | How should sign-up emails be sent? Supabase's built-in sender only delivers to members of your Supabase team, at most 2 an hour ([docs](https://supabase.com/docs/guides/auth/auth-smtp)), so your family could not confirm an account or reset a password. | Connect a free outside email sender. You enter its password in Supabase only. The steps come with the login pull request. |
| 2 | Can one person be in two households? The BRD doesn't say. | One at a time. The tables already allow more, so this can change later. |
| 3 | How many days before expiry counts as "soon" (P4)? The designs mark 2 days as a warning and 5 days as normal. | 3 days, the same for every item. |
| 4 | What about an item added by mistake? The BRD only allows used or wasted, which would leave a false price in the spending totals. | Add "Delete, added by mistake" on the edit screen, with a confirmation. It would also remove that item's price. This needs a small second migration. |
| 5 | Which name should the app show? The BRD says Kitchelf, you and the repo say Kitchelfy. The BRD also notes that Kitchelf is a US trademark for kitchen utensils, and Kitchelfy is very close to it. | Kitchelfy for family use. It sits in one config file, so check and change it before any public release. |

## Problems found in the BRD and designs

| Where | Problem | What the plan does |
| --- | --- | --- |
| P1, Add item | Category is required but the form has no field for it, and no list of categories is given. | Adds a dropdown: fruit and vegetables, dairy and eggs, meat and fish, bakery, grains and pasta, canned, frozen, snacks, drinks, spices and sauces, baking, other. |
| P5, Pantry | There is no used or wasted control in the design. | Adds a tick (used) and a bin (wasted) to each item, with Undo. |
| R5, Add item | Quantity and unit share one box, and the designs use "bag", which is not in the unit list. | Separate quantity box and unit dropdown. Bags are entered as "pack". |
| Account | It shows a permanent invite code, but only a scrambled copy is stored, so a code can be shown once only. | Shows the code when it is created, with Copy and Share. The owner can cancel it and make another. |
| Account | It shows a pending person, but the database has nowhere to keep who was invited. | Adds an optional name to each invite. |
| A3 | The sample code KTCH-4827 has only 10,000 combinations and could be guessed. | Uses 10 random letters and digits, such as ZPBD3-VSPK5. |
| Pantry | The filter shows Fridge, Freezer and Shelves, but locations are named "Fridge door", "Fridge drawer" and so on, with no grouping. | One filter button per location, with no groups. |
| Navigation | The BRD puts Account behind an icon on Home. Your request puts it in the bottom bar. | Follows your request: Home, Pantry, Account. This is reviewed when Recipes and Spending arrive. |
| Style | DM Sans has no Arabic letters. | Pairs it with IBM Plex Sans Arabic. |
| A6 | It doesn't say what happens when the last person leaves. | The household and its data are deleted, after a clear warning. |
| Data rules | Editing a quantity could mean "some was used" or "I typed it wrong". | It changes what is left at home. The purchase keeps the amount first entered. |
| Not stated | Expiry reminders, offline use, and data export (section 5) are not in your Phase 1 list. | Not built in Phase 1. Offline, the app opens and says there is no connection. Free Supabase projects have no automatic backups, so export is the first thing to add next. |

The BRD colors pass the readable contrast level (4.5 to 1) in both light and dark for text, accent, warning and buttons.

## Database

The migration is [`supabase/migrations/20261230070000_initial_schema.sql`](../supabase/migrations/20261230070000_initial_schema.sql). It creates all 14 tables in BRD section 9, including the recipe tables that Phase 2 will use.

It differs from the BRD diagram in these ways:

- `household_id` is repeated on purchase lines, ingredients, steps and favorites. The database can then refuse to link one household's row to another's.
- Invites have an optional `label`, and most tables have a `created_at`.
- Price is the total paid for the line, not the price per unit.
- The photo storage area is left for Phase 2, when photos arrive.

How access is protected:

- Every table has row-level security, and signed-out visitors can reach nothing.
- Memberships and invites change only through database functions that check who is asking.
- Nobody can delete purchases or items through the app, so history stays.
- Deleting an account needs no secret key. An owner must hand over first if others remain.

Changing an item's category changes it for every item with that name in the household.

## Set up the database (browser only)

Do these in order. Supabase applies older migration files at the next merge after connecting, so connect before merging.

1. In Supabase, open your project, then **Project Settings**, **Integrations**, **GitHub**.
2. Authorize GitHub and choose the Kitchelfy repository.
3. Set the working directory to `.` and the production branch to `main`. Turn on **Deploy to production**. Leave automatic branching off, because it is a paid feature.
4. Press **Enable integration**.
5. Merge the pull request that adds this file. Supabase then applies the migration.
6. On GitHub, open the latest commit on `main` and look for a green Supabase check. A failure appears only there. In Supabase, **Database**, **Migrations** should list `20261230070000`.

From then on, merging a pull request with a migration changes the live database.

If the integration doesn't work, tell Claude before pasting the migration into the SQL Editor. Supabase doesn't record pasted files, and would try to apply them again later.

## Run the isolation test

1. Open [`supabase/tests/household_isolation.sql`](../supabase/tests/household_isolation.sql) on GitHub and press the copy button.
2. In Supabase, open **SQL Editor**, start a new query, paste, and press **Run**. If Supabase warns about destructive statements, that is expected: they only act on the test's own data.
3. The first row should say `ALL PASSED`, `125 of 125 checks passed`. Any failures are listed next.

The test makes two pretend households and has one attack the other in every table. It then undoes everything, and the last check confirms that no test data is left. Run it again after every migration.

## Pull requests

Each step is one pull request, with its own instructions for testing in the browser.

1. **Plan and database** (this one).
2. **App shell and hosting**: the name config file, colors, light and dark, English and Arabic, bottom bar, installable app, automatic checks, and Cloudflare Pages setup.
3. **Login**: sign up, log in, reset password, sign out, language and appearance. It uses a password, not emailed links, because on iPhone a link opens in Safari and not in the installed app.
4. **Household**: create, invite, join, remove, leave, hand over, delete account.
5. **Locations**: add, rename, delete.
6. **Pantry list and Add item**: price, store and dates, sorted by expiry with highlighting.
7. **Search, filter, edit, used and wasted**, with Undo.
8. **Home and final checks**: the use-soon list, then every acceptance point in BRD section 8, in both languages and both color modes.

Lists refresh when the app is opened or returned to, so two phones stay in step without a live connection.

## Keys

The app needs the Supabase project URL and the *publishable* key. Both are safe in a browser because row-level security does the protecting. You will enter them in Cloudflare Pages in step 3. The secret key and the database password are never needed, so never paste them anywhere.

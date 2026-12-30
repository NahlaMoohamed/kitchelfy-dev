-- Initial schema: every table in section 9 of docs/BRD.md, with row-level security.
--
-- How access works
--   * Signed-in users reach a row only through their household membership.
--   * Signed-out users (role "anon") can reach nothing.
--   * Memberships and invites change only through the functions in part 6,
--     never by writing to the tables directly.
--   * household_id is repeated on child tables so that the database itself
--     refuses to link a row to another household's product, store or location.

-- ---------------------------------------------------------------------------
-- 1. Fixed lists
-- ---------------------------------------------------------------------------

-- One unit list for pantry items, purchases and recipe ingredients (R5, 9.2).
create domain public.unit_code as text
  constraint unit_code_known check (value in
    ('g', 'kg', 'ml', 'l', 'cup', 'tbsp', 'tsp', 'piece', 'pack', 'to_taste'));

-- Stored as codes so the app can show them in English or Arabic.
create domain public.category_code as text
  constraint category_code_known check (value in
    ('fruit_veg', 'dairy_eggs', 'meat_fish', 'bakery', 'grains_pasta', 'canned',
     'frozen', 'snacks', 'drinks', 'spices_sauces', 'baking', 'other'));

-- ---------------------------------------------------------------------------
-- 2. Tables
-- ---------------------------------------------------------------------------

create table public.profiles (
  id           uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default '' check (char_length(display_name) <= 80),
  language     text not null default 'en' check (language in ('en', 'ar')),
  theme        text not null default 'system' check (theme in ('system', 'light', 'dark')),
  created_at   timestamptz not null default now()
);

create table public.households (
  id         uuid primary key default gen_random_uuid(),
  name       text not null check (name = btrim(name) and char_length(name) between 1 and 80),
  created_at timestamptz not null default now()
);

create table public.household_members (
  household_id uuid not null references public.households (id) on delete cascade,
  user_id      uuid not null references public.profiles (id) on delete cascade,
  role         text not null check (role in ('owner', 'member')),
  joined_at    timestamptz not null default now(),
  primary key (household_id, user_id)
);
create index household_members_user_idx on public.household_members (user_id);

create table public.invites (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  code_hash    text not null unique,
  label        text check (char_length(label) between 1 and 80), -- who it is for, optional
  created_by   uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now(),
  expires_at   timestamptz not null default now() + interval '7 days',
  used_at      timestamptz
);
create index invites_household_idx on public.invites (household_id);
create index invites_created_by_idx on public.invites (created_by);

create table public.locations (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  name         text not null check (name = btrim(name) and char_length(name) between 1 and 60),
  created_at   timestamptz not null default now(),
  unique (household_id, id)
);
create unique index locations_name_key on public.locations (household_id, lower(name));

create table public.stores (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  name         text not null check (name = btrim(name) and char_length(name) between 1 and 80),
  created_at   timestamptz not null default now(),
  unique (household_id, id)
);
create unique index stores_name_key on public.stores (household_id, lower(name));

create table public.products (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  name         text not null check (name = btrim(name) and char_length(name) between 1 and 120),
  category     public.category_code not null default 'other',
  created_at   timestamptz not null default now(),
  unique (household_id, id)
);
create unique index products_name_key on public.products (household_id, lower(name));

create table public.purchases (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  store_id     uuid,
  purchased_on date not null,
  source       text not null default 'manual' check (source in ('manual', 'receipt', 'photo', 'order')),
  receipt_path text,
  created_at   timestamptz not null default now(),
  unique (household_id, id),
  foreign key (household_id, store_id) references public.stores (household_id, id)
);
create index purchases_date_idx on public.purchases (household_id, purchased_on);
create index purchases_store_idx on public.purchases (household_id, store_id);

create table public.purchase_lines (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  purchase_id  uuid not null,
  product_id   uuid not null,
  quantity     numeric(12, 3) not null check (quantity > 0),
  unit         public.unit_code not null check (unit <> 'to_taste'),
  price_aed    numeric(10, 2) check (price_aed >= 0), -- total paid for the line, not per unit
  created_at   timestamptz not null default now(),
  unique (household_id, id),
  foreign key (household_id, purchase_id) references public.purchases (household_id, id) on delete cascade,
  foreign key (household_id, product_id) references public.products (household_id, id)
);
create index purchase_lines_purchase_idx on public.purchase_lines (household_id, purchase_id);
create index purchase_lines_product_idx on public.purchase_lines (household_id, product_id);

create table public.pantry_items (
  id               uuid primary key default gen_random_uuid(),
  household_id     uuid not null references public.households (id) on delete cascade,
  product_id       uuid not null,
  purchase_line_id uuid,
  location_id      uuid,
  quantity         numeric(12, 3) not null check (quantity > 0),
  unit             public.unit_code not null check (unit <> 'to_taste'),
  expiry_date      date,
  status           text not null default 'active' check (status in ('active', 'used', 'wasted')),
  closed_at        timestamptz,
  created_at       timestamptz not null default now(),
  check ((status = 'active') = (closed_at is null)),
  foreign key (household_id, product_id) references public.products (household_id, id),
  foreign key (household_id, purchase_line_id) references public.purchase_lines (household_id, id),
  -- Deleting a location keeps its items and leaves them without a location.
  foreign key (household_id, location_id) references public.locations (household_id, id)
    on delete set null (location_id)
);
create index pantry_items_list_idx on public.pantry_items (household_id, status, expiry_date);
create index pantry_items_product_idx on public.pantry_items (household_id, product_id);
create index pantry_items_line_idx on public.pantry_items (household_id, purchase_line_id);
create index pantry_items_location_idx on public.pantry_items (household_id, location_id);

-- Phase 2 tables. Created and protected now; no screens use them yet.

create table public.recipes (
  id              uuid primary key default gen_random_uuid(),
  household_id    uuid not null references public.households (id) on delete cascade,
  created_by      uuid references public.profiles (id) on delete set null,
  title           text not null check (title = btrim(title) and char_length(title) between 1 and 200),
  photo_path      text,
  source_platform text check (source_platform in ('instagram', 'youtube', 'other')),
  source_url      text check (source_url ~* '^https://'),
  time_minutes    integer check (time_minutes > 0),
  servings        integer check (servings > 0),
  created_at      timestamptz not null default now(),
  unique (household_id, id)
);
create index recipes_created_by_idx on public.recipes (created_by);

create table public.recipe_ingredients (
  id           uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households (id) on delete cascade,
  recipe_id    uuid not null,
  product_id   uuid,
  name         text not null check (char_length(btrim(name)) between 1 and 120),
  quantity     numeric(12, 3) check (quantity > 0),
  unit         public.unit_code not null,
  position     integer not null check (position > 0),
  check ((unit = 'to_taste') = (quantity is null)),
  foreign key (household_id, recipe_id) references public.recipes (household_id, id) on delete cascade,
  foreign key (household_id, product_id) references public.products (household_id, id)
);
create index recipe_ingredients_recipe_idx on public.recipe_ingredients (household_id, recipe_id, position);
create index recipe_ingredients_product_idx on public.recipe_ingredients (household_id, product_id);

create table public.recipe_steps (
  id            uuid primary key default gen_random_uuid(),
  household_id  uuid not null references public.households (id) on delete cascade,
  recipe_id     uuid not null,
  step_no       integer not null check (step_no > 0),
  instruction   text not null check (char_length(btrim(instruction)) between 1 and 4000),
  timer_seconds integer check (timer_seconds > 0),
  -- Deferrable so one statement can renumber steps when they are reordered.
  unique (recipe_id, step_no) deferrable initially immediate,
  foreign key (household_id, recipe_id) references public.recipes (household_id, id) on delete cascade
);
create index recipe_steps_recipe_idx on public.recipe_steps (household_id, recipe_id);

create table public.recipe_favorites (
  user_id      uuid not null,
  recipe_id    uuid not null,
  household_id uuid not null,
  created_at   timestamptz not null default now(),
  primary key (user_id, recipe_id),
  foreign key (household_id, recipe_id) references public.recipes (household_id, id) on delete cascade,
  -- Leaving a household also removes that person's favorites in it.
  foreign key (household_id, user_id) references public.household_members (household_id, user_id) on delete cascade
);
create index recipe_favorites_recipe_idx on public.recipe_favorites (household_id, recipe_id);
create index recipe_favorites_member_idx on public.recipe_favorites (household_id, user_id);

-- ---------------------------------------------------------------------------
-- 3. Membership lookups for the policies
-- ---------------------------------------------------------------------------
-- They live in a schema the API does not expose. "security definer" lets them
-- read household_members without triggering that table's own policy.

create schema private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create function private.my_household_ids()
returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select household_id from public.household_members where user_id = (select auth.uid())
$$;

create function private.my_owned_household_ids()
returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select household_id from public.household_members
  where user_id = (select auth.uid()) and role = 'owner'
$$;

create function private.my_housemate_ids()
returns setof uuid
language sql stable security definer set search_path = ''
as $$
  select other.user_id
  from public.household_members mine
  join public.household_members other using (household_id)
  where mine.user_id = (select auth.uid())
$$;

revoke all on all functions in schema private from public, anon, authenticated;
grant execute on function private.my_household_ids(), private.my_owned_household_ids(),
  private.my_housemate_ids() to authenticated;

-- ---------------------------------------------------------------------------
-- 4. Grants and row-level security
-- ---------------------------------------------------------------------------

alter table public.profiles           enable row level security;
alter table public.households         enable row level security;
alter table public.household_members  enable row level security;
alter table public.invites            enable row level security;
alter table public.locations          enable row level security;
alter table public.stores             enable row level security;
alter table public.products           enable row level security;
alter table public.purchases          enable row level security;
alter table public.purchase_lines     enable row level security;
alter table public.pantry_items       enable row level security;
alter table public.recipes            enable row level security;
alter table public.recipe_ingredients enable row level security;
alter table public.recipe_steps       enable row level security;
alter table public.recipe_favorites   enable row level security;

-- Start from nothing, because older Supabase projects grant everything by default.
revoke all on public.profiles, public.households, public.household_members, public.invites,
  public.locations, public.stores, public.products, public.purchases, public.purchase_lines,
  public.pantry_items, public.recipes, public.recipe_ingredients, public.recipe_steps,
  public.recipe_favorites
  from public, anon, authenticated;

grant select on public.profiles, public.households, public.household_members,
  public.locations, public.stores, public.products, public.purchases, public.purchase_lines,
  public.pantry_items, public.recipes, public.recipe_ingredients, public.recipe_steps,
  public.recipe_favorites
  to authenticated;

-- Profiles: people see themselves and the people they live with.
grant update (display_name, language, theme) on public.profiles to authenticated;
create policy "read own and housemates" on public.profiles for select to authenticated
  using (id = (select auth.uid()) or id in (select private.my_housemate_ids()));
create policy "update own" on public.profiles for update to authenticated
  using (id = (select auth.uid())) with check (id = (select auth.uid()));

-- Households: members read, the owner renames.
grant update (name) on public.households to authenticated;
create policy "members read" on public.households for select to authenticated
  using (id in (select private.my_household_ids()));
create policy "owner renames" on public.households for update to authenticated
  using (id in (select private.my_owned_household_ids()))
  with check (id in (select private.my_owned_household_ids()));

-- Memberships: read only. Changes go through the functions in part 6.
create policy "members read" on public.household_members for select to authenticated
  using (household_id in (select private.my_household_ids()));

-- Invites: the owner lists and cancels them. The hash is not readable by anyone.
grant select (id, household_id, label, created_by, created_at, expires_at, used_at), delete
  on public.invites to authenticated;
create policy "owner reads" on public.invites for select to authenticated
  using (household_id in (select private.my_owned_household_ids()));
create policy "owner cancels unused" on public.invites for delete to authenticated
  using (household_id in (select private.my_owned_household_ids()) and used_at is null);

-- Pantry data: any member of the household. household_id can never be updated,
-- and there is no delete on items, purchases, products or stores, so history stays.
grant insert, delete, update (name)                  on public.locations to authenticated;
grant insert, update (name)                          on public.stores    to authenticated;
grant insert, update (name, category)                on public.products  to authenticated;
grant insert, update (store_id, purchased_on)        on public.purchases to authenticated;
grant insert, update (product_id, quantity, unit, price_aed) on public.purchase_lines to authenticated;
grant insert, update (product_id, purchase_line_id, location_id, quantity, unit, expiry_date, status)
  on public.pantry_items to authenticated;

create policy "members only" on public.locations for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members only" on public.stores for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members only" on public.products for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members only" on public.purchases for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members only" on public.purchase_lines for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members only" on public.pantry_items for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));

-- Recipes: any member of the household. Favorites: only the person who saved them.
grant insert, delete, update (title, photo_path, source_platform, source_url, time_minutes, servings)
  on public.recipes to authenticated;
grant insert, delete, update (product_id, name, quantity, unit, position)
  on public.recipe_ingredients to authenticated;
grant insert, delete, update (step_no, instruction, timer_seconds)
  on public.recipe_steps to authenticated;
grant insert, delete on public.recipe_favorites to authenticated;

create policy "members read" on public.recipes for select to authenticated
  using (household_id in (select private.my_household_ids()));
create policy "members add as themselves" on public.recipes for insert to authenticated
  with check (household_id in (select private.my_household_ids()) and created_by = (select auth.uid()));
create policy "members edit" on public.recipes for update to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members delete" on public.recipes for delete to authenticated
  using (household_id in (select private.my_household_ids()));
create policy "members only" on public.recipe_ingredients for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "members only" on public.recipe_steps for all to authenticated
  using (household_id in (select private.my_household_ids()))
  with check (household_id in (select private.my_household_ids()));
create policy "own favorites only" on public.recipe_favorites for all to authenticated
  using (user_id = (select auth.uid()) and household_id in (select private.my_household_ids()))
  with check (user_id = (select auth.uid()) and household_id in (select private.my_household_ids()));

-- ---------------------------------------------------------------------------
-- 5. Triggers
-- ---------------------------------------------------------------------------

-- Every new login gets a profile.
create function private.create_profile()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, language)
  values (
    new.id,
    left(btrim(coalesce(new.raw_user_meta_data ->> 'display_name', '')), 80),
    case when new.raw_user_meta_data ->> 'language' = 'ar' then 'ar' else 'en' end
  );
  return new;
end
$$;

create trigger create_profile after insert on auth.users
  for each row execute function private.create_profile();

-- Logins that existed before this migration.
insert into public.profiles (id) select id from auth.users on conflict do nothing;

-- closed_at follows status, including when "used" or "wasted" is undone.
create function private.set_closed_at()
returns trigger
language plpgsql set search_path = ''
as $$
begin
  if new.status = 'active' then
    new.closed_at := null;
  elsif tg_op = 'INSERT' or old.status = 'active' then
    new.closed_at := now();
  end if;
  return new;
end
$$;

create trigger set_closed_at before insert or update of status on public.pantry_items
  for each row execute function private.set_closed_at();

-- Every household keeps at least one owner, whatever removes a member (including
-- deleting a login in the Supabase dashboard). A household with nobody left is deleted.
create function private.keep_an_owner()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  perform 1 from public.households where id = old.household_id for update;
  if not found then
    return null;
  end if;
  if exists (select 1 from public.household_members
             where household_id = old.household_id and role = 'owner') then
    return null;
  end if;
  if exists (select 1 from public.household_members where household_id = old.household_id) then
    raise exception 'household_needs_owner';
  end if;
  delete from public.households where id = old.household_id;
  return null;
end
$$;

create constraint trigger keep_an_owner after delete or update on public.household_members
  deferrable initially deferred
  for each row execute function private.keep_an_owner();

revoke all on function private.create_profile(), private.set_closed_at(), private.keep_an_owner()
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- 6. Actions the app calls
-- ---------------------------------------------------------------------------
-- Errors are short codes that the app translates. The household functions are
-- "security definer", so each one checks the caller itself.

-- A person belongs to one household at a time for now. The tables allow several,
-- so lifting this later means changing only this check.
create function private.require_no_household()
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  -- Locking the profile stops two requests at once from joining two households.
  perform 1 from public.profiles where id = me for update;
  if not found then
    raise exception 'not_signed_in';
  end if;
  if exists (select 1 from public.household_members where user_id = me) then
    raise exception 'already_in_household';
  end if;
  return me;
end
$$;

-- Locks the household and confirms that the caller owns it.
create function private.require_owner(p_household_id uuid)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  perform 1 from public.households where id = p_household_id for update;
  if not exists (select 1 from public.household_members
                 where household_id = p_household_id and user_id = me and role = 'owner') then
    raise exception 'owner_only';
  end if;
  return me;
end
$$;

revoke all on function private.require_no_household(), private.require_owner(uuid)
  from public, anon, authenticated;

-- The app passes starting locations in the person's language.
create function public.create_household(p_name text, p_locations text[] default '{}')
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.require_no_household();
  new_id uuid;
begin
  if cardinality(p_locations) > 20 then
    raise exception 'too_many_locations';
  end if;
  insert into public.households (name) values (btrim(p_name)) returning id into new_id;
  insert into public.household_members (household_id, user_id, role) values (new_id, me, 'owner');
  insert into public.locations (household_id, name)
    select new_id, btrim(l) from unnest(p_locations) as l
    on conflict do nothing;
  return new_id;
end
$$;

-- Returns the code once. Only its hash is stored, so it cannot be shown again.
create function public.create_invite(p_household_id uuid, p_label text default null)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.require_owner(p_household_id);
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; -- 32 characters, no I, O, 0 or 1
  -- The bytes used below are fully random; a UUID's fixed bits are in bytes 6 and 8.
  random_bytes bytea := uuid_send(gen_random_uuid());
  code text := '';
  i integer;
begin
  foreach i in array array[0, 1, 2, 3, 4, 5, 9, 10, 11, 12] loop
    code := code || substr(alphabet, (get_byte(random_bytes, i) & 31) + 1, 1);
  end loop;
  insert into public.invites (household_id, code_hash, label, created_by)
  values (p_household_id, encode(sha256(convert_to(code, 'UTF8')), 'hex'), nullif(btrim(p_label), ''), me);
  return substr(code, 1, 5) || '-' || substr(code, 6, 5);
end
$$;

create function public.redeem_invite(p_code text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.require_no_household();
  clean text := regexp_replace(upper(coalesce(p_code, '')), '[^A-Z0-9]', '', 'g');
  joined uuid;
begin
  -- One statement checks and uses the code, so two people cannot both use it.
  update public.invites set used_at = now()
  where code_hash = encode(sha256(convert_to(clean, 'UTF8')), 'hex')
    and used_at is null and expires_at > now()
  returning household_id into joined;
  if joined is null then
    raise exception 'invalid_invite'; -- same answer for unknown, used and expired
  end if;
  insert into public.household_members (household_id, user_id, role) values (joined, me, 'member');
  return joined;
end
$$;

create function public.remove_member(p_household_id uuid, p_user_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.require_owner(p_household_id);
begin
  if p_user_id = me then
    raise exception 'use_leave_household';
  end if;
  delete from public.household_members where household_id = p_household_id and user_id = p_user_id;
  if not found then
    raise exception 'member_not_found';
  end if;
end
$$;

create function public.transfer_ownership(p_household_id uuid, p_new_owner uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := private.require_owner(p_household_id);
begin
  if p_new_owner = me then
    return;
  end if;
  update public.household_members set role = 'owner'
  where household_id = p_household_id and user_id = p_new_owner;
  if not found then
    raise exception 'member_not_found';
  end if;
  update public.household_members set role = 'member'
  where household_id = p_household_id and user_id = me;
end
$$;

-- The last person leaving deletes the household and its data, so the app must
-- ask first and then pass p_delete_if_last.
create function public.leave_household(p_household_id uuid, p_delete_if_last boolean default false)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  my_role text;
begin
  perform 1 from public.households where id = p_household_id for update;
  select role into my_role from public.household_members
  where household_id = p_household_id and user_id = me;
  if my_role is null then
    raise exception 'not_a_member';
  end if;
  if not exists (select 1 from public.household_members
                 where household_id = p_household_id and user_id <> me) then
    if not p_delete_if_last then
      raise exception 'last_member';
    end if;
    delete from public.households where id = p_household_id;
    return;
  end if;
  if my_role = 'owner' and not exists (
    select 1 from public.household_members
    where household_id = p_household_id and user_id <> me and role = 'owner') then
    raise exception 'transfer_ownership_first';
  end if;
  delete from public.household_members where household_id = p_household_id and user_id = me;
end
$$;

-- Deletes the login, the profile and the favorites. A household that others use
-- stays; one that only this person used is deleted with its data.
create function public.delete_my_account()
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  membership record;
begin
  if me is null then
    raise exception 'not_signed_in';
  end if;
  for membership in select household_id from public.household_members where user_id = me loop
    perform public.leave_household(membership.household_id, true);
  end loop;
  delete from auth.users where id = me;
end
$$;

-- Adding and editing items. These run as the caller, so row-level security applies.

create function private.find_or_add_product(p_household_id uuid, p_name text, p_category text)
returns uuid
language sql set search_path = ''
as $$
  insert into public.products (household_id, name, category)
  values (p_household_id, btrim(p_name), p_category)
  on conflict (household_id, lower(name)) do update set category = excluded.category
  returning id
$$;

create function private.find_or_add_store(p_household_id uuid, p_name text)
returns uuid
language sql set search_path = ''
as $$
  insert into public.stores as s (household_id, name)
  select p_household_id, btrim(p_name) where btrim(p_name) <> ''
  on conflict (household_id, lower(name)) do update set name = s.name
  returning id
$$;

-- Records the purchase and its line. Returns null when no purchase details were given.
create function private.add_purchase(
  p_household_id uuid, p_product_id uuid, p_quantity numeric, p_unit text,
  p_price_aed numeric, p_store text, p_purchased_on date)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  new_purchase uuid;
  new_line uuid;
begin
  if p_price_aed is null and coalesce(btrim(p_store), '') = '' and p_purchased_on is null then
    return null;
  end if;
  if p_purchased_on is null then
    raise exception 'purchase_date_required';
  end if;
  insert into public.purchases (household_id, store_id, purchased_on)
  values (p_household_id, private.find_or_add_store(p_household_id, p_store), p_purchased_on)
  returning id into new_purchase;
  insert into public.purchase_lines (household_id, purchase_id, product_id, quantity, unit, price_aed)
  values (p_household_id, new_purchase, p_product_id, p_quantity, p_unit, p_price_aed)
  returning id into new_line;
  return new_line;
end
$$;

revoke all on function private.find_or_add_product(uuid, text, text),
  private.find_or_add_store(uuid, text),
  private.add_purchase(uuid, uuid, numeric, text, numeric, text, date)
  from public, anon;
grant execute on function private.find_or_add_product(uuid, text, text),
  private.find_or_add_store(uuid, text),
  private.add_purchase(uuid, uuid, numeric, text, numeric, text, date)
  to authenticated;

create function public.add_pantry_item(
  p_household_id uuid, p_name text, p_category text, p_quantity numeric, p_unit text,
  p_location_id uuid default null, p_expiry_date date default null,
  p_price_aed numeric default null, p_store text default null, p_purchased_on date default null)
returns uuid
language plpgsql set search_path = ''
as $$
declare
  product uuid := private.find_or_add_product(p_household_id, p_name, p_category);
  new_item uuid;
begin
  insert into public.pantry_items
    (household_id, product_id, purchase_line_id, location_id, quantity, unit, expiry_date)
  values (
    p_household_id, product,
    private.add_purchase(p_household_id, product, p_quantity, p_unit, p_price_aed, p_store, p_purchased_on),
    p_location_id, p_quantity, p_unit, p_expiry_date)
  returning id into new_item;
  return new_item;
end
$$;

-- Replaces every field of the item. The quantity is what is left at home, so it
-- does not change the quantity on the purchase line, which is what was bought.
create function public.update_pantry_item(
  p_item_id uuid, p_name text, p_category text, p_quantity numeric, p_unit text,
  p_location_id uuid default null, p_expiry_date date default null,
  p_price_aed numeric default null, p_store text default null, p_purchased_on date default null)
returns void
language plpgsql set search_path = ''
as $$
declare
  item public.pantry_items;
  product uuid;
  line uuid;
begin
  select * into item from public.pantry_items where id = p_item_id for update;
  if not found then
    raise exception 'item_not_found';
  end if;
  product := private.find_or_add_product(item.household_id, p_name, p_category);
  line := item.purchase_line_id;
  if line is null then
    line := private.add_purchase(item.household_id, product, p_quantity, p_unit,
                                 p_price_aed, p_store, p_purchased_on);
  else
    if p_purchased_on is null then
      raise exception 'purchase_date_required';
    end if;
    update public.purchase_lines set product_id = product, price_aed = p_price_aed where id = line;
    update public.purchases
    set store_id = private.find_or_add_store(item.household_id, p_store), purchased_on = p_purchased_on
    where id = (select purchase_id from public.purchase_lines where id = line);
  end if;
  update public.pantry_items
  set product_id = product, purchase_line_id = line, location_id = p_location_id,
      quantity = p_quantity, unit = p_unit, expiry_date = p_expiry_date
  where id = p_item_id;
end
$$;

-- Signed-in users only.
revoke all on function
  public.create_household(text, text[]), public.create_invite(uuid, text), public.redeem_invite(text),
  public.remove_member(uuid, uuid), public.transfer_ownership(uuid, uuid),
  public.leave_household(uuid, boolean), public.delete_my_account(),
  public.add_pantry_item(uuid, text, text, numeric, text, uuid, date, numeric, text, date),
  public.update_pantry_item(uuid, text, text, numeric, text, uuid, date, numeric, text, date)
  from public, anon;
grant execute on function
  public.create_household(text, text[]), public.create_invite(uuid, text), public.redeem_invite(text),
  public.remove_member(uuid, uuid), public.transfer_ownership(uuid, uuid),
  public.leave_household(uuid, boolean), public.delete_my_account(),
  public.add_pantry_item(uuid, text, text, numeric, text, uuid, date, numeric, text, date),
  public.update_pantry_item(uuid, text, text, numeric, text, uuid, date, numeric, text, date)
  to authenticated;

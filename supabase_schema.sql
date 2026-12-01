-- شيفرة إنشاء الجداول في Supabase (PostgreSQL) لدعم المزامنة بين الهاتف والكمبيوتر
create table if not exists accounts (
  id uuid primary key,
  name text not null,
  type text not null,
  currency text not null default 'YER',
  updated_at bigint not null,
  is_deleted integer not null default 0
);

create table if not exists categories (
  id uuid primary key,
  title text not null,
  kind text not null,
  updated_at bigint not null,
  is_deleted integer not null default 0
);

create table if not exists transactions (
  id uuid primary key,
  account_id uuid references accounts(id),
  category_id uuid references categories(id),
  amount double precision not null,
  type text not null,
  note text,
  transaction_date bigint not null,
  updated_at bigint not null,
  is_deleted integer not null default 0
);

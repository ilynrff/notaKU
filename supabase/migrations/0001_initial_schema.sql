-- NotaKu Fase 2: Migrasi Schema Awal, RLS, dan Trigger Konsistensi
-- Catatan:
-- - Dijalankan satu kali pada project Supabase baru (PostgreSQL, READ COMMITTED).
-- - Aplikasi NotaKu melakukan mutasi satu nota atau satu penanda libur per transaksi.
-- - Operasi massal lintas banyak tanggal/toko tidak didukung tanpa penguncian global tambahan.

BEGIN;

-- Schema internal untuk fungsi pembantu yang tidak diekspos oleh Supabase Data API.
CREATE SCHEMA IF NOT EXISTS private;

-- ============================================================================
-- 1. TABEL UTAMA
-- ============================================================================

CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users (id) ON DELETE CASCADE,
  display_name text NOT NULL DEFAULT ''
    CHECK (char_length(display_name) <= 120),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.stores (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid()
    REFERENCES auth.users (id) ON DELETE CASCADE,
  name text NOT NULL
    CHECK (
      char_length(
        btrim(
          name,
          E' \t\n\r\f\013\u00a0\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u202f\u205f\u3000'
        )
      ) BETWEEN 1 AND 80
      AND name ~ '\S'
    ),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_stores_id_user_id UNIQUE (id, user_id)
);

CREATE UNIQUE INDEX idx_stores_user_lower_name
  ON public.stores (
    user_id,
    lower(
      btrim(
        name,
        E' \t\n\r\f\013\u00a0\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u202f\u205f\u3000'
      )
    )
  );

CREATE INDEX idx_stores_user_active_name
  ON public.stores (user_id, is_active, name);

CREATE TABLE public.sales_notes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid()
    REFERENCES auth.users (id) ON DELETE CASCADE,
  store_id uuid NOT NULL,
  note_date date NOT NULL,
  amount bigint NOT NULL CHECK (amount > 0),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT fk_sales_notes_store_user
    FOREIGN KEY (store_id, user_id)
    REFERENCES public.stores (id, user_id)
    ON DELETE RESTRICT
);

CREATE INDEX idx_sales_notes_user_date
  ON public.sales_notes (user_id, note_date DESC);

CREATE INDEX idx_sales_notes_user_store_date
  ON public.sales_notes (user_id, store_id, note_date DESC);

CREATE INDEX idx_sales_notes_store_date
  ON public.sales_notes (store_id, note_date);

CREATE TABLE public.store_holidays (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid()
    REFERENCES auth.users (id) ON DELETE CASCADE,
  store_id uuid NOT NULL,
  holiday_date date NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_store_holidays_store_date UNIQUE (store_id, holiday_date),
  CONSTRAINT fk_store_holidays_store_user
    FOREIGN KEY (store_id, user_id)
    REFERENCES public.stores (id, user_id)
    ON DELETE RESTRICT
);

CREATE INDEX idx_store_holidays_user_date
  ON public.store_holidays (user_id, holiday_date DESC);

CREATE TABLE public.saved_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL DEFAULT auth.uid()
    REFERENCES auth.users (id) ON DELETE CASCADE,
  report_scope text NOT NULL
    CHECK (report_scope IN ('all_stores', 'single_store')),
  store_id uuid NULL
    REFERENCES public.stores (id) ON DELETE SET NULL,
  store_name_snapshot text NOT NULL
    CHECK (
      char_length(
        btrim(
          store_name_snapshot,
          E' \t\n\r\f\013\u00a0\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u202f\u205f\u3000'
        )
      ) BETWEEN 1 AND 80
      AND store_name_snapshot ~ '\S'
    ),
  start_date date NOT NULL,
  end_date date NOT NULL CHECK (end_date >= start_date),
  total_amount bigint NOT NULL CHECK (total_amount >= 0),
  report_text text NOT NULL
    CHECK (
      char_length(
        btrim(
          report_text,
          E' \t\n\r\f\013\u00a0\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u202f\u205f\u3000'
        )
      ) > 0
      AND report_text ~ '\S'
    ),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_saved_reports_scope_store
    CHECK (report_scope <> 'all_stores' OR store_id IS NULL)
);

CREATE INDEX idx_saved_reports_user_created
  ON public.saved_reports (user_id, created_at DESC);

-- ============================================================================
-- 2. FUNGSI PEMBANTU & TRIGGER (VOLATILE EKSPLISIT & search_path = '')
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.prevent_user_id_change()
RETURNS trigger
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  IF NEW.user_id IS DISTINCT FROM OLD.user_id THEN
    RAISE EXCEPTION 'Perubahan kepemilikan data (user_id) tidak diizinkan.'
      USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$$;

-- Satu-satunya fungsi SECURITY DEFINER: membuat profil awal saat user Auth dibuat.
-- Menggunakan search_path = '' dan nama objek berkualifikasi schema lengkap.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
VOLATILE
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_display_name text;
BEGIN
  v_display_name := pg_catalog.left(
    pg_catalog.btrim(
      coalesce(NEW.raw_user_meta_data ->> 'display_name', ''),
      E' \t\n\r\f\013\u00a0\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200a\u202f\u205f\u3000'
    ),
    120
  );

  INSERT INTO public.profiles (id, display_name)
  VALUES (NEW.id, v_display_name)
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

-- Fungsi internal di schema private (tidak diekspos oleh Supabase Data API).
-- Mengunci pasangan (store_id, tanggal) dengan mengurutkan tuple integer aktual (k1, k2)
-- yang diterima pg_advisory_xact_lock agar bebas deadlock meski terjadi hash collision.
CREATE OR REPLACE FUNCTION private.lock_store_day_pair(
  p_store_1 uuid,
  p_date_1 date,
  p_store_2 uuid DEFAULT NULL,
  p_date_2 date DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  a1 integer;
  a2 integer;
  b1 integer;
  b2 integer;
BEGIN
  IF p_store_1 IS NULL OR p_date_1 IS NULL THEN
    RAISE EXCEPTION 'Parameter kunci pertama (store_id, tanggal) wajib diisi.';
  END IF;

  a1 := pg_catalog.hashtext(p_store_1::text);
  a2 := (p_date_1 - DATE '2000-01-01');

  IF p_store_2 IS NULL OR p_date_2 IS NULL THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(a1, a2);
    RETURN;
  END IF;

  b1 := pg_catalog.hashtext(p_store_2::text);
  b2 := (p_date_2 - DATE '2000-01-01');

  -- Jika OLD dan NEW menghasilkan pasangan integer identik, ambil lock satu kali saja.
  IF a1 = b1 AND a2 = b2 THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(a1, a2);
  ELSIF a1 < b1 OR (a1 = b1 AND a2 < b2) THEN
    PERFORM pg_catalog.pg_advisory_xact_lock(a1, a2);
    PERFORM pg_catalog.pg_advisory_xact_lock(b1, b2);
  ELSE
    PERFORM pg_catalog.pg_advisory_xact_lock(b1, b2);
    PERFORM pg_catalog.pg_advisory_xact_lock(a1, a2);
  END IF;
END;
$$;

-- Trigger konsistensi pada sales_notes (mendukung pola mutasi satu baris per transaksi).
-- VOLATILE memastikan SPI berjalan read-write dan memperoleh snapshot READ COMMITTED terbaru.
CREATE OR REPLACE FUNCTION public.sync_holiday_on_sales_note()
RETURNS trigger
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    PERFORM private.lock_store_day_pair(OLD.store_id, OLD.note_date);
    RETURN OLD;
  ELSIF TG_OP = 'UPDATE' THEN
    PERFORM private.lock_store_day_pair(
      OLD.store_id,
      OLD.note_date,
      NEW.store_id,
      NEW.note_date
    );
    DELETE FROM public.store_holidays sh
    WHERE sh.store_id = NEW.store_id
      AND sh.holiday_date = NEW.note_date
      AND sh.user_id = NEW.user_id;
    RETURN NEW;
  ELSE
    -- TG_OP = 'INSERT'
    PERFORM private.lock_store_day_pair(NEW.store_id, NEW.note_date);
    DELETE FROM public.store_holidays sh
    WHERE sh.store_id = NEW.store_id
      AND sh.holiday_date = NEW.note_date
      AND sh.user_id = NEW.user_id;
    RETURN NEW;
  END IF;
END;
$$;

-- Trigger penolakan penandaan libur jika sudah ada nota pada toko dan tanggal yang sama.
CREATE OR REPLACE FUNCTION public.reject_holiday_if_sales_note_exists()
RETURNS trigger
LANGUAGE plpgsql
VOLATILE
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  PERFORM private.lock_store_day_pair(NEW.store_id, NEW.holiday_date);

  IF EXISTS (
    SELECT 1
    FROM public.sales_notes sn
    WHERE sn.store_id = NEW.store_id
      AND sn.note_date = NEW.holiday_date
      AND sn.user_id = NEW.user_id
  ) THEN
    RAISE EXCEPTION 'Tanggal tidak dapat ditandai libur karena sudah memiliki nota penjualan.'
      USING ERRCODE = '23514';
  END IF;

  RETURN NEW;
END;
$$;

-- ============================================================================
-- 3. PEMASANGAN TRIGGER
-- ============================================================================

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_stores_updated_at
  BEFORE UPDATE ON public.stores
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_stores_prevent_user_id_change
  BEFORE UPDATE ON public.stores
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_user_id_change();

CREATE TRIGGER trg_sales_notes_updated_at
  BEFORE UPDATE ON public.sales_notes
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_sales_notes_prevent_user_id_change
  BEFORE UPDATE ON public.sales_notes
  FOR EACH ROW
  EXECUTE FUNCTION public.prevent_user_id_change();

CREATE TRIGGER trg_sales_notes_sync_holiday
  BEFORE INSERT OR UPDATE OF store_id, note_date OR DELETE ON public.sales_notes
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_holiday_on_sales_note();

CREATE TRIGGER trg_store_holidays_reject_if_note_exists
  BEFORE INSERT ON public.store_holidays
  FOR EACH ROW
  EXECUTE FUNCTION public.reject_holiday_if_sales_note_exists();

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- 4. HAK AKSES SCHEMA, TABEL, & FUNGSI
-- ============================================================================

REVOKE ALL ON SCHEMA private FROM PUBLIC, anon, authenticated;
GRANT USAGE ON SCHEMA private TO authenticated;

REVOKE ALL ON TABLE
  public.profiles,
  public.stores,
  public.sales_notes,
  public.store_holidays,
  public.saved_reports
FROM PUBLIC, anon, authenticated;

GRANT SELECT, INSERT, UPDATE ON TABLE public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.stores TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.sales_notes TO authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.store_holidays TO authenticated;
GRANT SELECT, INSERT, DELETE ON TABLE public.saved_reports TO authenticated;

REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.lock_store_day_pair(uuid, date, uuid, date)
  FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.set_updated_at() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.prevent_user_id_change() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.sync_holiday_on_sales_note() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.reject_holiday_if_sales_note_exists() FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION private.lock_store_day_pair(uuid, date, uuid, date)
  TO authenticated;
GRANT EXECUTE ON FUNCTION public.set_updated_at() TO authenticated;
GRANT EXECUTE ON FUNCTION public.prevent_user_id_change() TO authenticated;
GRANT EXECUTE ON FUNCTION public.sync_holiday_on_sales_note() TO authenticated;
GRANT EXECUTE ON FUNCTION public.reject_holiday_if_sales_note_exists() TO authenticated;

-- ============================================================================
-- 5. ROW LEVEL SECURITY (RLS) & POLICIES
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.store_holidays ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.saved_reports ENABLE ROW LEVEL SECURITY;

-- profiles
CREATE POLICY profiles_select_own
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = id);

CREATE POLICY profiles_insert_own
  ON public.profiles
  FOR INSERT
  TO authenticated
  WITH CHECK ((SELECT auth.uid()) = id);

CREATE POLICY profiles_update_own
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = id)
  WITH CHECK ((SELECT auth.uid()) = id);

-- stores
CREATE POLICY stores_select_own
  ON public.stores
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

CREATE POLICY stores_insert_own
  ON public.stores
  FOR INSERT
  TO authenticated
  WITH CHECK ((SELECT auth.uid()) = user_id);

CREATE POLICY stores_update_own
  ON public.stores
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK ((SELECT auth.uid()) = user_id);

CREATE POLICY stores_delete_own
  ON public.stores
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

-- sales_notes
CREATE POLICY sales_notes_select_own
  ON public.sales_notes
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

CREATE POLICY sales_notes_insert_own
  ON public.sales_notes
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND EXISTS (
      SELECT 1
      FROM public.stores s
      WHERE s.id = store_id
        AND s.user_id = (SELECT auth.uid())
    )
  );

CREATE POLICY sales_notes_update_own
  ON public.sales_notes
  FOR UPDATE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id)
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND EXISTS (
      SELECT 1
      FROM public.stores s
      WHERE s.id = store_id
        AND s.user_id = (SELECT auth.uid())
    )
  );

CREATE POLICY sales_notes_delete_own
  ON public.sales_notes
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

-- store_holidays (tanpa policy UPDATE; penanda libur hanya INSERT dan DELETE)
CREATE POLICY store_holidays_select_own
  ON public.store_holidays
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

CREATE POLICY store_holidays_insert_own
  ON public.store_holidays
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND EXISTS (
      SELECT 1
      FROM public.stores s
      WHERE s.id = store_id
        AND s.user_id = (SELECT auth.uid())
    )
  );

CREATE POLICY store_holidays_delete_own
  ON public.store_holidays
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

-- saved_reports (snapshot immutable: tanpa policy UPDATE)
CREATE POLICY saved_reports_select_own
  ON public.saved_reports
  FOR SELECT
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

CREATE POLICY saved_reports_insert_own
  ON public.saved_reports
  FOR INSERT
  TO authenticated
  WITH CHECK (
    (SELECT auth.uid()) = user_id
    AND (
      (report_scope = 'all_stores' AND store_id IS NULL)
      OR (
        report_scope = 'single_store'
        AND store_id IS NOT NULL
        AND EXISTS (
          SELECT 1
          FROM public.stores s
          WHERE s.id = store_id
            AND s.user_id = (SELECT auth.uid())
        )
      )
    )
  );

CREATE POLICY saved_reports_delete_own
  ON public.saved_reports
  FOR DELETE
  TO authenticated
  USING ((SELECT auth.uid()) = user_id);

COMMIT;

-- 1. Drop overly permissive base access policies
DROP POLICY IF EXISTS "Authenticated users base access" ON public.profiles;
DROP POLICY IF EXISTS "Authenticated users base access" ON public.test_results;
DROP POLICY IF EXISTS "Authenticated users base access" ON public.user_roles;
DROP POLICY IF EXISTS "Authenticated users base access" ON public.group_members;
DROP POLICY IF EXISTS "Authenticated users base access" ON public.event_invitations;
DROP POLICY IF EXISTS "Authenticated users base access" ON public.meloria_admins;

-- 2. Helper: user ids of members that share a group with the viewer
CREATE OR REPLACE FUNCTION public.get_group_member_user_ids(_user_id uuid)
RETURNS SETOF uuid
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT p.id
  FROM public.group_members gm
  JOIN public.profiles p ON p.email = gm.email
  WHERE gm.group_id IN (SELECT public.get_user_group_ids(_user_id))
$$;

REVOKE ALL ON FUNCTION public.get_group_member_user_ids(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_group_member_user_ids(uuid) TO authenticated;

-- 3. Recreate public-role policies as authenticated-only, and add group-scoped access

-- profiles
DROP POLICY IF EXISTS "Meloria admins can delete profiles" ON public.profiles;
DROP POLICY IF EXISTS "Meloria admins can insert profiles" ON public.profiles;
DROP POLICY IF EXISTS "Meloria admins can update all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Meloria admins can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;

CREATE POLICY "Meloria admins can delete profiles" ON public.profiles FOR DELETE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can insert profiles" ON public.profiles FOR INSERT TO authenticated WITH CHECK (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can update all profiles" ON public.profiles FOR UPDATE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can view all profiles" ON public.profiles FOR SELECT TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Users can update their own profile" ON public.profiles FOR UPDATE TO authenticated USING (auth.uid() = id);
CREATE POLICY "Users can view their own profile" ON public.profiles FOR SELECT TO authenticated USING (auth.uid() = id);
CREATE POLICY "Company admins can view their group member profiles" ON public.profiles FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'hr') AND id IN (SELECT public.get_group_member_user_ids(auth.uid())));

-- test_results
DROP POLICY IF EXISTS "Meloria admins can delete test results" ON public.test_results;
DROP POLICY IF EXISTS "Meloria admins can view all test results" ON public.test_results;
DROP POLICY IF EXISTS "Users can insert their own test results" ON public.test_results;
DROP POLICY IF EXISTS "Users can update their own test results" ON public.test_results;
DROP POLICY IF EXISTS "Users can view their own test results" ON public.test_results;

CREATE POLICY "Meloria admins can delete test results" ON public.test_results FOR DELETE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can view all test results" ON public.test_results FOR SELECT TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Users can insert their own test results" ON public.test_results FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can update their own test results" ON public.test_results FOR UPDATE TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Users can view their own test results" ON public.test_results FOR SELECT TO authenticated USING (auth.uid() = user_id);
CREATE POLICY "Company admins can view their group test results" ON public.test_results FOR SELECT TO authenticated
USING (public.has_role(auth.uid(), 'hr') AND user_id IN (SELECT public.get_group_member_user_ids(auth.uid())));

-- user_roles
DROP POLICY IF EXISTS "Meloria admins can update all user_roles" ON public.user_roles;
DROP POLICY IF EXISTS "Meloria admins can view all user_roles" ON public.user_roles;
DROP POLICY IF EXISTS "Users can view their own roles" ON public.user_roles;

CREATE POLICY "Meloria admins can update all user_roles" ON public.user_roles FOR UPDATE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can view all user_roles" ON public.user_roles FOR SELECT TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Users can view their own roles" ON public.user_roles FOR SELECT TO authenticated USING (auth.uid() = user_id);

-- group_members
DROP POLICY IF EXISTS "Users can view group members in their groups" ON public.group_members;
CREATE POLICY "Users can view group members in their groups" ON public.group_members FOR SELECT TO authenticated
USING (group_id IN (SELECT public.get_user_group_ids(auth.uid())));

-- company_groups
DROP POLICY IF EXISTS "Users can view their company groups" ON public.company_groups;
CREATE POLICY "Users can view their company groups" ON public.company_groups FOR SELECT TO authenticated
USING (id IN (SELECT public.get_user_group_ids(auth.uid())));

-- events
DROP POLICY IF EXISTS "Meloria admins can delete events" ON public.events;
DROP POLICY IF EXISTS "Meloria admins can insert events" ON public.events;
DROP POLICY IF EXISTS "Meloria admins can update events" ON public.events;
DROP POLICY IF EXISTS "Meloria admins can view all events" ON public.events;
DROP POLICY IF EXISTS "Users can view events in their groups" ON public.events;

CREATE POLICY "Meloria admins can delete events" ON public.events FOR DELETE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can insert events" ON public.events FOR INSERT TO authenticated WITH CHECK (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can update events" ON public.events FOR UPDATE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can view all events" ON public.events FOR SELECT TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Users can view events in their groups" ON public.events FOR SELECT TO authenticated
USING (group_id IN (SELECT public.get_user_group_ids(auth.uid())));

-- event_invitations
DROP POLICY IF EXISTS "Meloria admins can delete invitations" ON public.event_invitations;
DROP POLICY IF EXISTS "Meloria admins can insert invitations" ON public.event_invitations;
DROP POLICY IF EXISTS "Meloria admins can view all invitations" ON public.event_invitations;
DROP POLICY IF EXISTS "Users can update their own invitations" ON public.event_invitations;
DROP POLICY IF EXISTS "Users can view their own invitations" ON public.event_invitations;

CREATE POLICY "Meloria admins can delete invitations" ON public.event_invitations FOR DELETE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can insert invitations" ON public.event_invitations FOR INSERT TO authenticated WITH CHECK (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Meloria admins can view all invitations" ON public.event_invitations FOR SELECT TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Users can update their own invitations" ON public.event_invitations FOR UPDATE TO authenticated USING (user_email = public.get_user_email(auth.uid()));
CREATE POLICY "Users can view their own invitations" ON public.event_invitations FOR SELECT TO authenticated USING (user_email = public.get_user_email(auth.uid()));

-- meloria_admins
DROP POLICY IF EXISTS "Meloria admins can delete meloria_admins" ON public.meloria_admins;
CREATE POLICY "Meloria admins can delete meloria_admins" ON public.meloria_admins FOR DELETE TO authenticated USING (public.is_meloria_admin(auth.uid()));
CREATE POLICY "Users can view their own admin membership" ON public.meloria_admins FOR SELECT TO authenticated USING (user_id = auth.uid());

-- 4. Restrict last sign-in lookup to Meloria admins
CREATE OR REPLACE FUNCTION public.get_user_last_sign_in(_user_id uuid)
RETURNS timestamp with time zone
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  result timestamptz;
BEGIN
  IF NOT public.is_meloria_admin(auth.uid()) THEN
    RETURN NULL;
  END IF;
  SELECT last_sign_in_at INTO result FROM auth.users WHERE id = _user_id;
  RETURN result;
END;
$$;

-- 5. Lock down SECURITY DEFINER function execution + fix mutable search paths
CREATE OR REPLACE FUNCTION public.delete_email(queue_name text, message_id bigint)
RETURNS boolean LANGUAGE sql SECURITY DEFINER SET search_path TO ''
AS $$ SELECT pgmq.delete(queue_name, message_id); $$;

CREATE OR REPLACE FUNCTION public.enqueue_email(queue_name text, payload jsonb)
RETURNS bigint LANGUAGE sql SECURITY DEFINER SET search_path TO ''
AS $$ SELECT pgmq.send(queue_name, payload); $$;

CREATE OR REPLACE FUNCTION public.read_email_batch(queue_name text, batch_size integer, vt integer)
RETURNS TABLE(msg_id bigint, read_ct integer, message jsonb)
LANGUAGE sql SECURITY DEFINER SET search_path TO ''
AS $$ SELECT msg_id, read_ct, message FROM pgmq.read(queue_name, vt, batch_size); $$;

CREATE OR REPLACE FUNCTION public.move_to_dlq(source_queue text, dlq_name text, message_id bigint, payload jsonb)
RETURNS bigint LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $$
DECLARE new_id BIGINT;
BEGIN
  SELECT pgmq.send(dlq_name, payload) INTO new_id;
  PERFORM pgmq.delete(source_queue, message_id);
  RETURN new_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $$ BEGIN NEW.updated_at = NOW(); RETURN NEW; END; $$;

-- Internal / service-only functions: not callable by app users
REVOKE ALL ON FUNCTION public.delete_email(text, bigint) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.enqueue_email(text, jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.read_email_batch(text, integer, integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.move_to_dlq(text, text, bigint, jsonb) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.email_queue_dispatch() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.delete_email(text, bigint) TO service_role;
GRANT EXECUTE ON FUNCTION public.enqueue_email(text, jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.read_email_batch(text, integer, integer) TO service_role;
GRANT EXECUTE ON FUNCTION public.move_to_dlq(text, text, bigint, jsonb) TO service_role;
GRANT EXECUTE ON FUNCTION public.email_queue_dispatch() TO service_role;

-- Policy/auth helpers: signed-in users only, never anonymous
REVOKE ALL ON FUNCTION public.has_role(uuid, app_role) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.is_meloria_admin(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_user_group_ids(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_user_email(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_user_last_sign_in(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, app_role) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_meloria_admin(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_group_ids(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_email(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_user_last_sign_in(uuid) TO authenticated, service_role;
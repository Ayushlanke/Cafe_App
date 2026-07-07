-- Supabase Database Setup - Complete RPC Abstraction
-- Run these SQL commands in your Supabase SQL Editor
-- NO TABLE REFERENCES ON CLIENT SIDE - Everything through semantic RPC functions

-- 1. Create app_users table
CREATE TABLE IF NOT EXISTS public.app_users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    username TEXT UNIQUE NOT NULL,
    email TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT username_length CHECK (char_length(username) >= 3 AND char_length(username) <= 20),
    CONSTRAINT username_format CHECK (username ~ '^[a-zA-Z0-9_]+$'),
    CONSTRAINT email_format CHECK (email IS NULL OR email ~ '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
);

-- 2. Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_app_users_username ON public.app_users(username);
CREATE INDEX IF NOT EXISTS idx_app_users_email ON public.app_users(email) WHERE email IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_app_users_created_at ON public.app_users(created_at);

-- 3. Create trigger for updated_at
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_app_users_updated_at
    BEFORE UPDATE ON public.app_users
    FOR EACH ROW
    EXECUTE FUNCTION public.handle_updated_at();

-- 4. Enable Row Level Security (RLS)
ALTER TABLE public.app_users ENABLE ROW LEVEL SECURITY;

-- 5. Create RESTRICTIVE RLS Policies - Users can ONLY READ their own data
-- NO INSERT, UPDATE, or DELETE policies = No direct table access

-- Policy: Users can only read their own data
CREATE POLICY "Users can read own data only" ON public.app_users
    FOR SELECT
    USING (auth.uid() = id);

-- NO OTHER POLICIES - All modifications must go through RPC functions

-- 7. SEMANTIC RPC FUNCTIONS - Complete abstraction from database structure

-- RPC: Check username availability
CREATE OR REPLACE FUNCTION public.check_username_availability(
    username_input TEXT
)
RETURNS BOOLEAN AS $$
DECLARE
    username_clean TEXT;
BEGIN
    username_clean := lower(trim(username_input));
    
    -- Validate username format
    IF char_length(username_clean) < 3 OR char_length(username_clean) > 20 THEN
        RETURN FALSE;
    END IF;

    IF NOT (username_clean ~ '^[a-zA-Z0-9_]+$') THEN
        RETURN FALSE;
    END IF;

    -- Check if username is available
    RETURN NOT EXISTS (SELECT 1 FROM public.app_users WHERE username = username_clean);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RPC: Create user profile
CREATE OR REPLACE FUNCTION public.create_user_profile(
    username_input TEXT,
    email_input TEXT DEFAULT NULL
)
RETURNS JSONB AS $$
DECLARE
    current_user_id UUID;
    username_clean TEXT;
    email_clean TEXT;
    result JSONB;
BEGIN
    -- Get current user ID
    current_user_id := auth.uid();
    IF current_user_id IS NULL THEN
        RAISE EXCEPTION 'User not authenticated';
    END IF;

    -- Clean and validate inputs
    username_clean := lower(trim(username_input));
    email_clean := CASE WHEN email_input IS NOT NULL THEN trim(email_input) ELSE NULL END;

    -- Validate username
    IF char_length(username_clean) < 3 OR char_length(username_clean) > 20 THEN
        RAISE EXCEPTION 'Username must be 3-20 characters long';
    END IF;

    IF NOT (username_clean ~ '^[a-zA-Z0-9_]+$') THEN
        RAISE EXCEPTION 'Username can only contain letters, numbers, and underscores';
    END IF;

    -- Check if username already exists
    IF EXISTS (SELECT 1 FROM public.app_users WHERE username = username_clean) THEN
        RAISE EXCEPTION 'Username already exists';
    END IF;

    -- Insert user record
    INSERT INTO public.app_users (id, username, email)
    VALUES (current_user_id, username_clean, email_clean);

    -- Return user data
    SELECT jsonb_build_object(
        'id', id,
        'username', username,
        'email', email,
        'created_at', created_at,
        'updated_at', updated_at
    ) INTO result
    FROM public.app_users
    WHERE id = current_user_id;

    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RPC: Get user profile
CREATE OR REPLACE FUNCTION public.get_user_profile()
RETURNS JSONB AS $$
DECLARE
    current_user_id UUID;
    result JSONB;
BEGIN
    -- Get current user ID
    current_user_id := auth.uid();
    IF current_user_id IS NULL THEN
        RAISE EXCEPTION 'User not authenticated';
    END IF;

    -- Get user data
    SELECT jsonb_build_object(
        'id', id,
        'username', username,
        'email', email,
        'created_at', created_at,
        'updated_at', updated_at
    ) INTO result
    FROM public.app_users
    WHERE id = current_user_id;

    IF result IS NULL THEN
        RAISE EXCEPTION 'User profile not found';
    END IF;

    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RPC: Update contact email
CREATE OR REPLACE FUNCTION public.update_contact_email(
    email_input TEXT
)
RETURNS JSONB AS $$
DECLARE
    current_user_id UUID;
    email_clean TEXT;
    result JSONB;
BEGIN
    -- Get current user ID
    current_user_id := auth.uid();
    IF current_user_id IS NULL THEN
        RAISE EXCEPTION 'User not authenticated';
    END IF;

    -- Clean email
    email_clean := CASE WHEN email_input IS NOT NULL AND trim(email_input) != '' THEN trim(email_input) ELSE NULL END;

    -- Validate email format if provided
    IF email_clean IS NOT NULL AND NOT (email_clean ~ '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$') THEN
        RAISE EXCEPTION 'Invalid email format';
    END IF;

    -- Update email
    UPDATE public.app_users 
    SET email = email_clean
    WHERE id = current_user_id;

    -- Return updated user data
    SELECT jsonb_build_object(
        'id', id,
        'username', username,
        'email', email,
        'created_at', created_at,
        'updated_at', updated_at
    ) INTO result
    FROM public.app_users
    WHERE id = current_user_id;

    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- RPC: Validate current session
CREATE OR REPLACE FUNCTION public.validate_current_session()
RETURNS JSONB AS $$
DECLARE
    current_user_id UUID;
    result JSONB;
BEGIN
    current_user_id := auth.uid();
    
    IF current_user_id IS NULL THEN
        RETURN jsonb_build_object('valid', false, 'error', 'No authentication');
    END IF;

    -- Check if user exists and is valid
    SELECT jsonb_build_object(
        'valid', true,
        'user', jsonb_build_object(
            'id', id,
            'username', username,
            'email', email,
            'created_at', created_at
        )
    ) INTO result
    FROM public.app_users
    WHERE id = current_user_id;

    IF result IS NULL THEN
        RETURN jsonb_build_object('valid', false, 'error', 'User profile not found');
    END IF;

    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- 8. Grant permissions to RPC functions ONLY
REVOKE ALL ON public.app_users FROM authenticated;

-- Grant only SELECT on tables (for RLS to work)
GRANT SELECT ON public.app_users TO authenticated;

-- Grant execute permissions on essential RPC functions only
GRANT EXECUTE ON FUNCTION public.check_username_availability(TEXT) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.create_user_profile(TEXT, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_user_profile() TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_contact_email(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.validate_current_session() TO authenticated;
-- GRANT EXECUTE ON FUNCTION public.remove_user_account() TO authenticated; -- DISABLED

-- Setup complete!
-- Summary of Simplified RPC Authentication System:
-- 1. Client has ZERO table references
-- 2. Essential authentication operations only
-- 3. Clean business logic abstraction
-- 4. RLS security with no direct table access
-- 5. Simple, maintainable architecture
-- 6. Database schema completely hidden from client 
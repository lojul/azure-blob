-- Job Descriptions Schema for Supabase
-- Run this in the Supabase SQL Editor

-- Job Descriptions Table
CREATE TABLE job_descriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  file_name TEXT,

  -- Core fields
  job_title TEXT,
  company TEXT,
  department TEXT,
  location TEXT,
  employment_type TEXT,

  -- Experience & Education
  experience_years_min INT,
  experience_years_max INT,
  education_level TEXT,

  -- Salary
  salary_min INT,
  salary_max INT,

  -- Structured arrays
  required_skills JSONB DEFAULT '[]',
  preferred_skills JSONB DEFAULT '[]',
  responsibilities JSONB DEFAULT '[]',
  requirements JSONB DEFAULT '[]',

  -- Text
  summary TEXT,
  raw_text TEXT,

  -- Vector
  embedding vector(1536),

  -- Metadata
  status TEXT DEFAULT 'active',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Vector index for similarity search
CREATE INDEX idx_jd_embedding ON job_descriptions
USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);

-- Index on status for filtering
CREATE INDEX idx_jd_status ON job_descriptions(status);

-- Index on job_title for lookup
CREATE INDEX idx_jd_title ON job_descriptions(job_title);

-- Match function for Resume→Jobs search (future use)
CREATE OR REPLACE FUNCTION match_jobs(
  query_embedding float[],
  match_count INT DEFAULT 10
)
RETURNS TABLE (
  id UUID,
  job_title TEXT,
  company TEXT,
  location TEXT,
  required_skills JSONB,
  experience_years_min INT,
  summary TEXT,
  similarity FLOAT
) LANGUAGE sql AS $$
  SELECT
    j.id,
    j.job_title,
    j.company,
    j.location,
    j.required_skills,
    j.experience_years_min,
    j.summary,
    1 - (j.embedding <=> query_embedding::vector(1536)) AS similarity
  FROM job_descriptions j
  WHERE j.embedding IS NOT NULL AND j.status = 'active'
  ORDER BY j.embedding <=> query_embedding::vector(1536)
  LIMIT match_count;
$$;

-- Function to get JD with embedding as array (for n8n compatibility)
-- Note: Returns embedding as text in PostgreSQL array format "[0.1,0.2,...]"
CREATE OR REPLACE FUNCTION get_jd_with_embedding(jd_id UUID)
RETURNS TABLE (
  id UUID,
  job_title TEXT,
  company TEXT,
  department TEXT,
  location TEXT,
  employment_type TEXT,
  experience_years_min INT,
  experience_years_max INT,
  education_level TEXT,
  required_skills JSONB,
  preferred_skills JSONB,
  responsibilities JSONB,
  requirements JSONB,
  summary TEXT,
  embedding_text TEXT
) LANGUAGE sql AS $$
  SELECT
    j.id,
    j.job_title,
    j.company,
    j.department,
    j.location,
    j.employment_type,
    j.experience_years_min,
    j.experience_years_max,
    j.education_level,
    j.required_skills,
    j.preferred_skills,
    j.responsibilities,
    j.requirements,
    j.summary,
    j.embedding::text AS embedding_text
  FROM job_descriptions j
  WHERE j.id = jd_id;
$$;

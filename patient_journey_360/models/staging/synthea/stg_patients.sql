

{{ config(materialized='table') }}

select
    id as patient_id,
    safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ',birthDate) as birth_date,
    safe.parse_timestamp('%Y-%m-%dT%H:%M:%SZ',deceased.dateTime) as death_date,
    gender,
    -- Extracting specific identifiers if needed
    -- Standardizing address (Synthea uses nested arrays)
    address[SAFE_OFFSET(0)].city as city,
    address[SAFE_OFFSET(0)].state as state,
    address[SAFE_OFFSET(0)].postalCode as postal_code,
    -- Metadata below
    current_timestamp() as _dbt_updated_at
from {{ source('fhir_synthea', 'patient') }}
limit {{ var('limit_size') }}


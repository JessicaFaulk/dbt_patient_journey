
{{ config(materialized='ephemeral') }}

select
    id as patient_id
from {{ source('fhir_synthea', 'patient') }}
limit {{ var('limit_size') }}



{{
    config(
        materialized='incremental',
        unique_key='claim_id',
        incremental_strategy='merge'
    )
}}

select
    id as claim_id,
    patient.patientId as patient_id,
    billablePeriod.start as bill_date,
    total.value as claimed_amount,
    status as claim_status, 
    meta.lastUpdated as updated_at
from {{ source('fhir_synthea', 'claim') }}
where patient.patientId in (select patient_id from {{ ref('int_cohort') }})


{% if is_incremental() %}
  -- This filter only applies on incremental runs
  -- It ensures we only process data newer than the max date already in the table
  and meta.lastUpdated > (select max(meta.lastUpdated) from {{ this }})
{% endif %}


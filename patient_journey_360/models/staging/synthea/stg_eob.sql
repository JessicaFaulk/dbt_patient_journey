

{{
    config(
        materialized='incremental',
        unique_key='eob_id',
        incremental_strategy='merge'
    )
}}


select
    id as eob_id,
    claim.claimId as related_claim_id,
    patient.patientId as patient_id,
    totalCost.value as total_adjudicated_cost,
    item[SAFE_OFFSET(0)].serviced.period.start as service_date,
    outcome as adjudication_outcome,
    meta.lastUpdated as updated_at
from {{ source('fhir_synthea', 'explanation_of_benefit') }}
where patient.patientId in (select patient_id from {{ ref('int_cohort') }})


{% if is_incremental() %}
  -- This filter only applies on incremental runs
  -- It ensures we only process data newer than the max date already in the table
  and meta.lastUpdated > (select max(meta.lastUpdated) from {{ this }})
{% endif %}




{{
    config(
        materialized='incremental',
        unique_key=['event_id', 'event_type'],
        incremental_strategy='merge'
    )
}}


-- We stack all clinical events into one timeline
with events as (
    -- 1. Encounters
    select
        encounter_id as event_id,
        patient_id,
        start_timestamp as event_date,
        'Encounter' as event_type,
        encounter_class as event_details
    from {{ ref('stg_encounters') }}

    union all

    -- 2. Observations
    select
        observation_id as event_id,
        patient_id,
        cast(effective_at as timestamp) as event_date,
        'Observation' as event_type,
        observation_type || ': ' || result_value as event_details
    from {{ ref('stg_observations') }}

    union all

    -- 3. Conditions
    select
        condition_id as event_id,
        patient_id,
        cast(diagnosed_at as timestamp) as event_date,
        'Condition' as event_type,
        condition_description as event_details
        from {{ ref('stg_conditions') }}

    union all 

    -- 4. claims
    select 
        claim_id as event_id,
        patient_id, 
        cast(bill_date as timestamp) as event_date, 
        'Claim' as event_type, 
        'Claim' as event_details
        from {{ ref('stg_claims') }}

    union all

    -- 5. EOBs
    select 
        eob_id as event_id,
        patient_id,
        cast(service_date as timestamp) as event_date,
        'EOB' as event_type,
        'EOB' as event_details
        from {{ ref('stg_eob') }}

),


enriched_events as (
    select
        *,
        -- 1. Sequence within the journey
        row_number() over (partition by patient_id order by event_date) as event_seq,
        
        -- 2. Time delta from previous event
        timestamp_diff(
            event_date, 
            lag(event_date) over (partition by patient_id order by event_date), 
            day
        ) as days_since_prev_event,

        -- 3. Running total of events (Acuity)
        count(*) over (partition by patient_id order by event_date rows between unbounded preceding and current row) as cumulative_event_count
    from events
)

select * from enriched_events

{% if is_incremental() %}
  -- This filter only applies on incremental runs
  -- It ensures we only process data newer than the max date already in the table
  WHERE event_date > (select max(event_date) from {{ this }})
{% endif %}




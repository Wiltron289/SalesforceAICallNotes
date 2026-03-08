# AI Call Notes — Salesforce Integration

## Project Overview
REST endpoint in Salesforce that receives AI-generated call notes from Zoom and a CTI system, then creates records on a custom object (`AI_Call_Note__c`). The payload uses a structured, nested JSON format with sections for call summary, customer context, discussion points, risks, next steps, action items, and qualification.

On insert, qualification fields automatically sync to the related Opportunity (if one exists) without overwriting existing data.

## How It Works (End-to-End Flow)

1. **AI processes a recorded call** — generates a structured JSON summary with call details, customer context, discussion points, action items, and qualification data.
2. **Payload hits the REST endpoint** — `POST /services/apexrest/ai-call-notes` with Bearer token auth.
3. **`AICallNoteService` creates an AI Call Note record** — deserializes the JSON, maps each field to `AI_Call_Note__c`, and stores the raw payload for audit.
4. **Auto-matching resolves related records** — two-tier matching links the note to Contact/Lead, Account, Opportunity, and Event:
   - **Tier 1**: Match Event by `Location = meeting_id`
   - **Tier 2**: If no Event match, find Contact by `customer_email` → most recent Event; if no Contact, try Lead by email
   - Derives Account from Opportunity or Contact; determines Contact vs Lead from Event WhoId prefix (003 vs 00Q)
5. **`AICallNoteTrigger` fires after insert** — delegates to `AICallNoteQualificationSync`.
6. **`AICallNoteQualificationSync` syncs qualification fields to Opportunity** — with guardrails:
   - **Text fields** (Customer Story, Inception/Switcher, Business Challenges, Features & Benefits): only written if the Opp field is currently blank
   - **Checkbox fields** (Decision Maker Identified, Best Product Fit, Budget Confirmed, Timeline Confirmed, Verbal Commit): can only be flipped from false → true, never true → false
   - Only Opportunities that actually changed get updated (dirty-tracking)

## Org Details
- **Sandbox**: `joinhomebase--uat.sandbox.my.salesforce.com`
- **Sandbox Alias**: `MySandbox`
- **Username**: `lwilson@joinhomebase.com.uat`
- **Org ID**: `00Ddy000003ll09EAA`
- **API Version**: 62.0
- **Auth Method**: External Client App (ECA) with OAuth 2.0 Client Credentials flow

## Project Structure
```
SalesforceAICallNotes/
├── sfdx-project.json
├── INTEGRATION_GUIDE.md          # Handoff doc for external integrators
├── CLAUDE.md                     # This file
└── force-app/main/default/
    ├── classes/
    │   ├── AICallNoteService.cls              # REST endpoint (@RestResource)
    │   ├── AICallNoteService.cls-meta.xml
    │   ├── AICallNoteServiceTest.cls          # Test class (9 tests)
    │   ├── AICallNoteServiceTest.cls-meta.xml
    │   ├── AICallNoteQualificationSync.cls          # Opp sync handler
    │   ├── AICallNoteQualificationSync.cls-meta.xml
    │   ├── AICallNoteQualificationSyncTest.cls      # Test class (4 tests)
    │   └── AICallNoteQualificationSyncTest.cls-meta.xml
    ├── triggers/
    │   ├── AICallNoteTrigger.trigger          # After insert → calls sync handler
    │   └── AICallNoteTrigger.trigger-meta.xml
    ├── permissionsets/
    │   └── AI_Call_Notes_Read_All.permissionset-meta.xml
    └── objects/AI_Call_Note__c/
        ├── AI_Call_Note__c.object-meta.xml
        └── fields/   (38 field XMLs)
```

## Custom Object: AI_Call_Note__c

### Active fields — populated by handler
| Field | Type | Maps to payload |
|---|---|---|
| `Name` | AutoNumber (`ACN-{0000}`) | — |
| `Raw_Payload__c` | Long Text Area (131k) | full request body |
| `Meeting_ID__c` | Text (255) | `meeting_id` |
| `Customer_Email__c` | Email | `customer_email` |
| `Contact__c` | Lookup(Contact) | — (auto-matched from Event/email) |
| `Lead__c` | Lookup(Lead) | — (auto-matched from Event/email) |
| `Account__c` | Lookup(Account) | — (auto-matched from Event/Contact) |
| `Opportunity__c` | Lookup(Opportunity) | — (auto-matched from Event) |
| `Event_ID__c` | Text(18) | — (matched Event Id) |
| `Customer_Profile__c` | Long Text Area (32k) | `call_summary.customer_profile` |
| `Topics_Discussed__c` | Long Text Area (32k) | `call_summary.topics_discussed` |
| `Main_Challenges__c` | Long Text Area (32k) | `call_summary.main_challenges` |
| `Overall_Tone__c` | Text (255) | `call_summary.overall_tone` |
| `Deal_Momentum__c` | Text (255) | `call_summary.deal_momentum` |
| `Transcript_Partial__c` | Checkbox | `call_summary.transcript_partial` |
| `Company_Size__c` | Text (255) | `customer_context.company_size` |
| `Industry__c` | Text (255) | `customer_context.industry` |
| `Budget_Signals__c` | Long Text Area (10k) | `customer_context.budget_signals` |
| `Timeline_Signals__c` | Long Text Area (10k) | `customer_context.timeline_signals` |
| `Current_Tools__c` | Long Text Area (10k) | `customer_context.current_tools` (JSON) |
| `Pain_Points__c` | Long Text Area (10k) | `customer_context.pain_points` (JSON) |
| `Stakeholders__c` | Long Text Area (32k) | `customer_context.stakeholders` (JSON) |
| `Pricing_Discussion__c` | Long Text Area (32k) | `key_discussion_points.pricing_discussion` |
| `Implementation_Onboarding__c` | Long Text Area (32k) | `key_discussion_points.implementation_onboarding` |
| `Product_Areas_Discussed__c` | Long Text Area (10k) | `key_discussion_points.product_areas_discussed` (JSON) |
| `Feature_Questions__c` | Long Text Area (32k) | `key_discussion_points.feature_questions` (JSON) |
| `Integration_Topics__c` | Long Text Area (10k) | `key_discussion_points.integration_topics` (JSON) |
| `Risks_Or_Objections__c` | Long Text Area (32k) | `risks_or_objections` (JSON) |
| `Agreed_Next_Steps__c` | Long Text Area (32k) | `agreed_next_steps` (JSON) |
| `Action_Items_JSON__c` | Long Text Area (32k) | `action_items` (JSON) |
| `Customer_Story__c` | Long Text Area (10k) | `qualification.customer_story` |
| `Inception_Or_Switcher__c` | Text (255) | `qualification.inception_or_switcher` |
| `Decision_Maker_Identified__c` | Checkbox | `qualification.decision_maker_identified` |
| `Business_Challenges__c` | Long Text Area (500) | `qualification.business_challenges` |
| `Best_Product_Fit_Identified__c` | Checkbox | `qualification.best_product_fit_identified` |
| `Features_Benefits_Discussed__c` | Long Text Area (1500) | `qualification.features_and_benefits_discussed` |
| `Budget_Confirmed__c` | Checkbox | `qualification.budget_confirmed` |
| `Timeline_Confirmed__c` | Checkbox | `qualification.timeline_confirmed` |
| `Verbal_Commit__c` | Checkbox | `qualification.verbal_commit` |

## Qualification Sync: AI_Call_Note__c → Opportunity

The trigger-driven sync maps these fields from the call note to the Opportunity:

| AI_Call_Note__c Field | Opportunity Field | Sync Rule |
|---|---|---|
| `Customer_Story__c` | `Customer_Story__c` | Write if Opp field is blank |
| `Inception_Or_Switcher__c` | `Inception_or_Switcher__c` (picklist) | Write if Opp field is blank |
| `Decision_Maker_Identified__c` | `Decision_Maker_Identified__c` | Only false → true |
| `Business_Challenges__c` | `Business_Challenge__c` (no "s") | Write if Opp field is blank |
| `Best_Product_Fit_Identified__c` | `Best_Product_Fit_Identified__c` | Only false → true |
| `Features_Benefits_Discussed__c` | `Features_and_Benefits_Discussed__c` (has "and") | Write if Opp field is blank |
| `Budget_Confirmed__c` | `Budget_Confirmed__c` | Only false → true |
| `Timeline_Confirmed__c` | `Timeline_Confirmed__c` | Only false → true |
| `Verbal_Commit__c` | `Verbal_Commit__c` | Only false → true |

**Note the naming differences** between AI_Call_Note__c and Opportunity fields — these are handled in `AICallNoteQualificationSync.cls`.

## Qualification Booleans: String-to-Boolean Handling
The AI output sends boolean values as strings (`"True"`, `"False"`) rather than native booleans. The `getBoolString()` helper in `AICallNoteService` handles both formats — native booleans and case-insensitive string comparison.

## Endpoint
- **URL**: `POST /services/apexrest/ai-call-notes`
- **Auth**: Bearer token via Client Credentials flow
- **Payload**: Nested JSON (see INTEGRATION_GUIDE.md for full format and field reference)
- **Handler**: Deserializes to `Map<String, Object>`, extracts scalars, serializes arrays back to JSON strings

## Key Decisions
- Connected Apps are retired as of Spring '26 — using External Client Apps (ECAs) instead
- Client Credentials flow chosen for server-to-server (no browser/user interaction)
- OAuth scope limited to `api` only (not full access)
- `Meeting_ID__c` and `Customer_Email__c` are top-level fields from the API output
- 8 legacy fields (External_Call_ID__c, Call_Date_Time__c, Duration_Minutes__c, Summary__c, Action_Items__c, Sentiment__c, Source__c, Participants__c) have been removed
- `AI_Call_Notes_Read_All` permission set grants Read access to all custom fields (needs update for 9 new qualification fields)
- `Raw_Payload__c` stores the full JSON request body for debugging/auditing
- Auto Number naming: `ACN-{0000}`
- Array fields stored as JSON strings (e.g. `["HubSpot","Jira"]`)
- `Action_Items_JSON__c` avoids conflict with legacy `Action_Items__c`
- Two-tier auto-matching: Tier 1 matches Event by Location = meeting_id; Tier 2 finds Contact by email then most recent Event, falling back to Lead by email if no Contact found. Event WhoId prefix determines Contact (003) vs Lead (00Q). Derives Account/Opportunity from Event WhatId. Event_ID__c is Text(18) due to Activity lookup platform limitation.
- Qualification sync uses dirty-tracking — only updates Opportunities where at least one field actually changed
- Qualification sync is bulk-safe — handles multiple notes in a single trigger execution

## Tests
```bash
# Run all tests (13 total)
sf apex run test -n AICallNoteServiceTest -n AICallNoteQualificationSyncTest -o MySandbox --result-format human --wait 5
```

### AICallNoteServiceTest (9 tests)
- Full payload, partial payload, empty payload, invalid JSON
- Auto-match Tier 1 (Meeting ID → Event with Opp, Event with Lead)
- Auto-match Tier 2 (Customer Email → Contact → Event)
- Account derived from Contact (no Event)
- No match found

### AICallNoteQualificationSyncTest (4 tests)
- All fields populated on blank Opp
- No overwrite of existing text values
- Checkboxes never flip true → false
- No Opportunity on note (no error)

## Deploy Commands
```bash
# Authenticate to sandbox
sf org login web -a MySandbox -r https://test.salesforce.com

# Deploy
sf project deploy start --source-dir force-app -o MySandbox

# Run tests
sf apex run test -n AICallNoteServiceTest -n AICallNoteQualificationSyncTest -o MySandbox --result-format human --wait 5
```

## Status
- Sandbox: Deployed and passing (13/13 tests) as of 2026-03-06
- Production: Not yet deployed
- External Client App: Created in sandbox, OAuth configured
- Zoom integration: Not yet configured
- CTI integration: Not yet configured
- Permission set: Needs update to include 9 new qualification fields

## Future Considerations
- Update `AI_Call_Notes_Read_All` permission set with the 9 qualification fields
- Add more Source__c picklist values if additional integrations are added
- Consider IP allowlisting on the ECA (Trusted IP Ranges) for production
- Production deployment will need its own ECA + credentials
- This project will be wired into another project — the CLAUDE.md documents the full flow for handoff

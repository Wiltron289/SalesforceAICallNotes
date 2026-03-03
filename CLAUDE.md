# AI Call Notes — Salesforce Integration

## Project Overview
REST endpoint in Salesforce that receives AI-generated call notes from Zoom and a CTI system, then creates records on a custom object (`AI_Call_Note__c`). The payload uses a structured, nested JSON format with sections for call summary, customer context, discussion points, risks, next steps, and action items.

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
    │   ├── AICallNoteService.cls          # REST endpoint (@RestResource)
    │   ├── AICallNoteService.cls-meta.xml
    │   ├── AICallNoteServiceTest.cls      # Test class (4 tests)
    │   └── AICallNoteServiceTest.cls-meta.xml
    └── objects/AI_Call_Note__c/
        ├── AI_Call_Note__c.object-meta.xml
        └── fields/   (32 field XMLs)
```

## Custom Object: AI_Call_Note__c

### Legacy fields (still on object, no longer populated by handler)
| Field | Type |
|---|---|
| `External_Call_ID__c` | Text (255), Unique, External ID |
| `Call_Date_Time__c` | DateTime |
| `Duration_Minutes__c` | Number |
| `Summary__c` | Long Text Area (32k) |
| `Action_Items__c` | Long Text Area (10k) |
| `Sentiment__c` | Picklist |
| `Source__c` | Picklist |
| `Participants__c` | Text Area |

### Active fields — populated by handler
| Field | Type | Maps to payload |
|---|---|---|
| `Name` | AutoNumber (`ACN-{0000}`) | — |
| `Raw_Payload__c` | Long Text Area (131k) | full request body |
| `Contact__c` | Lookup(Contact) | — (auto-match TBD) |
| `Account__c` | Lookup(Account) | — (auto-match TBD) |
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

## Endpoint
- **URL**: `POST /services/apexrest/ai-call-notes`
- **Auth**: Bearer token via Client Credentials flow
- **Payload**: Nested JSON (see INTEGRATION_GUIDE.md for full format and field reference)
- **Handler**: Deserializes to `Map<String, Object>`, extracts scalars, serializes arrays back to JSON strings

## Key Decisions
- Connected Apps are retired as of Spring '26 — using External Client Apps (ECAs) instead
- Client Credentials flow chosen for server-to-server (no browser/user interaction)
- OAuth scope limited to `api` only (not full access)
- `External_Call_ID__c` is unique + external ID for deduplication across Zoom/CTI (legacy, kept on object)
- `Raw_Payload__c` stores the full JSON request body for debugging/auditing
- Auto Number naming: `ACN-{0000}`
- Array fields stored as JSON strings (e.g. `["HubSpot","Jira"]`)
- `Action_Items_JSON__c` avoids conflict with legacy `Action_Items__c`
- Contact/Account auto-matching temporarily removed (stakeholder format TBD)

## Deploy Commands
```bash
# Authenticate to sandbox
sf org login web -a MySandbox -r https://test.salesforce.com

# Deploy
sf project deploy start --source-dir force-app -o MySandbox

# Run tests
sf apex run test -n AICallNoteServiceTest -o MySandbox --result-format human --wait 5
```

## Status
- Sandbox: Needs redeployment after structured payload update
- Production: Not yet deployed
- External Client App: Created in sandbox, OAuth configured
- Zoom integration: Not yet configured
- CTI integration: Not yet configured

## Future Considerations
- Re-enable Contact/Account auto-matching once stakeholder format is finalized
- Add more Source__c picklist values if additional integrations are added
- Consider adding Opportunity__c lookup field
- Consider IP allowlisting on the ECA (Trusted IP Ranges) for production
- Production deployment will need its own ECA + credentials

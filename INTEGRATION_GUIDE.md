# AI Call Notes — Salesforce Integration Guide

## Authentication

This integration uses OAuth 2.0 Client Credentials flow.

**Token Endpoint:**
```
POST https://joinhomebase--uat.sandbox.my.salesforce.com/services/oauth2/token
```

**Credentials:**
| Field | Value |
|---|---|
| `grant_type` | `client_credentials` |
| `client_id` | `3MVG9nDqxWgBl2AfFCfOHTiijZH23QvDKyinZJ82rAmaTQtVz4kpWveLDR4Vka0J2ZGA9XzWg8XwBT7DMJQq6` |
| `client_secret` | `<GET FROM ADMIN — will be rotated before handoff>` |

**Example token request:**
```bash
curl -X POST https://joinhomebase--uat.sandbox.my.salesforce.com/services/oauth2/token \
  -d "grant_type=client_credentials" \
  -d "client_id=3MVG9nDqxWgBl2AfFCfOHTiijZH23QvDKyinZJ82rAmaTQtVz4kpWveLDR4Vka0J2ZGA9XzWg8XwBT7DMJQq6" \
  -d "client_secret=YOUR_SECRET_HERE"
```

**Response:**
```json
{
  "access_token": "00D...",
  "token_type": "Bearer",
  "scope": "api",
  "instance_url": "https://joinhomebase--uat.sandbox.my.salesforce.com"
}
```

## Creating an AI Call Note

**Endpoint:**
```
POST https://joinhomebase--uat.sandbox.my.salesforce.com/services/apexrest/ai-call-notes
```

**Headers:**
```
Authorization: Bearer <access_token>
Content-Type: application/json
```

## Request Payload

The payload uses a structured, nested format. All sections are optional — send only what you have.

```json
{
  "meeting_id": "mtg_abc123",
  "customer_email": "jane.doe@acme.com",
  "call_summary": {
    "customer_profile": "Mid-market SaaS company evaluating CRM migration",
    "topics_discussed": "CRM migration, pricing, timeline",
    "main_challenges": "Data migration complexity, user adoption",
    "overall_tone": "Cautiously optimistic",
    "deal_momentum": "Medium — needs internal approval",
    "transcript_partial": false
  },
  "customer_context": {
    "company_size": "200-500",
    "industry": "Financial Services",
    "current_tools": ["HubSpot", "Jira", "Slack"],
    "pain_points": ["Manual data entry", "No unified view"],
    "budget_signals": "Approved Q3 budget for tooling",
    "timeline_signals": "Go-live by September",
    "stakeholders": ["VP of Sales", "CTO", "RevOps Manager"]
  },
  "key_discussion_points": {
    "product_areas_discussed": ["Reporting", "Automations"],
    "feature_questions": ["Does it support custom dashboards?", "API rate limits?"],
    "pricing_discussion": "Standard tier vs. Enterprise",
    "integration_topics": ["Slack", "Jira"],
    "implementation_onboarding": "2-week onboarding program"
  },
  "risks_or_objections": [
    "Potential budget freeze in Q4",
    "Competing evaluation with Competitor X"
  ],
  "agreed_next_steps": [
    { "action": "Send proposal", "owner": "AE", "timing": "By Friday" },
    { "action": "Schedule technical deep-dive", "owner": "SE", "timing": "Next week" }
  ],
  "action_items": [
    { "task": "Prepare ROI deck", "owner": "AE", "timing": "Before next call" },
    { "task": "Share API docs", "owner": "SE", "timing": "Tomorrow" }
  ]
}
```

### Field Reference

#### Top-level scalars

| Field | Type | Salesforce Field | Max Size |
|---|---|---|---|
| `meeting_id` | String | `Meeting_ID__c` | 255 chars |
| `customer_email` | String (email) | `Customer_Email__c` | — |

#### `call_summary` — Call-level insights

| Field | Type | Salesforce Field | Max Size |
|---|---|---|---|
| `customer_profile` | String | `Customer_Profile__c` | 32,000 chars |
| `topics_discussed` | String | `Topics_Discussed__c` | 32,000 chars |
| `main_challenges` | String | `Main_Challenges__c` | 32,000 chars |
| `overall_tone` | String | `Overall_Tone__c` | 255 chars |
| `deal_momentum` | String | `Deal_Momentum__c` | 255 chars |
| `transcript_partial` | Boolean | `Transcript_Partial__c` | — |

#### `customer_context` — Customer background

| Field | Type | Salesforce Field | Max Size |
|---|---|---|---|
| `company_size` | String | `Company_Size__c` | 255 chars |
| `industry` | String | `Industry__c` | 255 chars |
| `current_tools` | String[] | `Current_Tools__c` | 10,000 chars (JSON) |
| `pain_points` | String[] | `Pain_Points__c` | 10,000 chars (JSON) |
| `budget_signals` | String | `Budget_Signals__c` | 10,000 chars |
| `timeline_signals` | String | `Timeline_Signals__c` | 10,000 chars |
| `stakeholders` | String[] | `Stakeholders__c` | 32,000 chars (JSON) |

#### `key_discussion_points` — What was talked about

| Field | Type | Salesforce Field | Max Size |
|---|---|---|---|
| `product_areas_discussed` | String[] | `Product_Areas_Discussed__c` | 10,000 chars (JSON) |
| `feature_questions` | String[] | `Feature_Questions__c` | 32,000 chars (JSON) |
| `pricing_discussion` | String | `Pricing_Discussion__c` | 32,000 chars |
| `integration_topics` | String[] | `Integration_Topics__c` | 10,000 chars (JSON) |
| `implementation_onboarding` | String | `Implementation_Onboarding__c` | 32,000 chars |

#### Top-level arrays

| Field | Type | Salesforce Field | Max Size |
|---|---|---|---|
| `risks_or_objections` | String[] | `Risks_Or_Objections__c` | 32,000 chars (JSON) |
| `agreed_next_steps` | Object[] `{action, owner, timing}` | `Agreed_Next_Steps__c` | 32,000 chars (JSON) |
| `action_items` | Object[] `{task, owner, timing}` | `Action_Items_JSON__c` | 32,000 chars (JSON) |

### Auto-populated fields

| Salesforce Field | Description |
|---|---|
| `Name` | Auto-number (`ACN-0001`, `ACN-0002`, ...) |
| `Raw_Payload__c` | The entire JSON request body is automatically stored (up to 131,072 chars). No action needed from the caller. |
| `Contact__c` | Auto-matched from Event or Contact email lookup |
| `Lead__c` | Auto-matched from Event WhoId (Lead) or Lead email lookup |
| `Account__c` | Auto-matched from Event WhatId, Opportunity.AccountId, or Contact.AccountId |
| `Opportunity__c` | Auto-matched when Event WhatId is an Opportunity |
| `Event_ID__c` | The Salesforce Event Id that was matched (Text, not a lookup) |

### Auto-Matching Behavior

When a call note is created, the system automatically attempts to link it to existing Salesforce records using a two-tier strategy:

**Tier 1 — Match by Meeting ID:**
If `meeting_id` is provided, the system looks for a Salesforce Event whose `Location` field matches the meeting ID. If found, `Contact__c`, `Account__c`, `Opportunity__c`, and `Event_ID__c` are populated from the Event's `WhoId` and `WhatId`.

**Tier 2 — Match by Customer Email:**
If Tier 1 finds no match and `customer_email` is provided, the system:
1. Looks up a Contact by email address
2. Finds the Contact's most recent Event (by `ActivityDateTime`)
3. Populates lookups from that Event's `WhoId`/`WhatId`
4. If no Event exists for the Contact, still sets `Contact__c` and derives `Account__c` from the Contact's Account
5. If no Contact is found, looks up a Lead by email and finds the Lead's most recent Event

**Field derivation from Events:**
- Event `WhoId` → `Contact__c` (when WhoId prefix is `003`) or `Lead__c` (when WhoId prefix is `00Q`)
- Event `WhatId` → `Opportunity__c` (when WhatId is an Opportunity) → `Account__c` from `Opportunity.AccountId`
- Event `WhatId` → `Account__c` (when WhatId is an Account)

All matching is best-effort — if no matches are found, the record is still created successfully with null lookup fields.

### Notes on array fields
- Array fields (`String[]` and `Object[]`) are stored as JSON strings on the Salesforce record
- Example: `["HubSpot","Jira","Slack"]` for simple arrays
- Example: `[{"action":"Send proposal","owner":"AE","timing":"By Friday"}]` for object arrays

## Response

**Success (200):**
```json
{
  "success": true,
  "recordId": "a3Ldy000007fLsTEAU",
  "message": "AI Call Note created successfully."
}
```

**Error (400):**
```json
{
  "success": false,
  "recordId": null,
  "message": "Error description here"
}
```

## Token Handling

- Access tokens expire (typically after 2 hours)
- When you get a `401 Unauthorized`, request a new token using the client credentials flow above
- No refresh tokens — just request a new access token each time

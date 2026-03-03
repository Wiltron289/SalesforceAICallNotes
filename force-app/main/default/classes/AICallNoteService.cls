@RestResource(urlMapping='/ai-call-notes')
global with sharing class AICallNoteService {

    global class CallNoteResponse {
        global Boolean success;
        global String recordId;
        global String message;
    }

    @HttpPost
    global static CallNoteResponse createCallNote() {
        RestRequest req = RestContext.request;
        CallNoteResponse res = new CallNoteResponse();

        try {
            String requestBody = req.requestBody.toString();
            Map<String, Object> payload = (Map<String, Object>) JSON.deserializeUntyped(requestBody);

            AI_Call_Note__c note = new AI_Call_Note__c();
            note.Raw_Payload__c = requestBody;

            // --- call_summary ---
            Map<String, Object> callSummary = getMap(payload, 'call_summary');
            if (callSummary != null) {
                note.Customer_Profile__c    = getString(callSummary, 'customer_profile');
                note.Topics_Discussed__c    = getString(callSummary, 'topics_discussed');
                note.Main_Challenges__c     = getString(callSummary, 'main_challenges');
                note.Overall_Tone__c        = getString(callSummary, 'overall_tone');
                note.Deal_Momentum__c       = getString(callSummary, 'deal_momentum');
                note.Transcript_Partial__c  = getBool(callSummary, 'transcript_partial');
            }

            // --- customer_context ---
            Map<String, Object> customerCtx = getMap(payload, 'customer_context');
            if (customerCtx != null) {
                note.Company_Size__c     = getString(customerCtx, 'company_size');
                note.Industry__c         = getString(customerCtx, 'industry');
                note.Budget_Signals__c   = getString(customerCtx, 'budget_signals');
                note.Timeline_Signals__c = getString(customerCtx, 'timeline_signals');
                note.Current_Tools__c    = serializeArray(customerCtx, 'current_tools');
                note.Pain_Points__c      = serializeArray(customerCtx, 'pain_points');
                note.Stakeholders__c     = serializeArray(customerCtx, 'stakeholders');
            }

            // --- key_discussion_points ---
            Map<String, Object> keyPoints = getMap(payload, 'key_discussion_points');
            if (keyPoints != null) {
                note.Pricing_Discussion__c        = getString(keyPoints, 'pricing_discussion');
                note.Implementation_Onboarding__c = getString(keyPoints, 'implementation_onboarding');
                note.Product_Areas_Discussed__c   = serializeArray(keyPoints, 'product_areas_discussed');
                note.Feature_Questions__c         = serializeArray(keyPoints, 'feature_questions');
                note.Integration_Topics__c        = serializeArray(keyPoints, 'integration_topics');
            }

            // --- top-level arrays ---
            note.Risks_Or_Objections__c = serializeArray(payload, 'risks_or_objections');
            note.Agreed_Next_Steps__c   = serializeArray(payload, 'agreed_next_steps');
            note.Action_Items_JSON__c   = serializeArray(payload, 'action_items');

            insert note;

            res.success  = true;
            res.recordId = note.Id;
            res.message  = 'AI Call Note created successfully.';

        } catch (Exception e) {
            res.success = false;
            res.message = e.getMessage();
            RestContext.response.statusCode = 400;
        }

        return res;
    }

    // --- Helper methods ---

    private static Map<String, Object> getMap(Map<String, Object> source, String key) {
        Object val = source.get(key);
        if (val instanceof Map<String, Object>) {
            return (Map<String, Object>) val;
        }
        return null;
    }

    private static String getString(Map<String, Object> source, String key) {
        Object val = source.get(key);
        return val != null ? String.valueOf(val) : null;
    }

    private static Boolean getBool(Map<String, Object> source, String key) {
        Object val = source.get(key);
        if (val instanceof Boolean) {
            return (Boolean) val;
        }
        return false;
    }

    private static String serializeArray(Map<String, Object> source, String key) {
        Object val = source.get(key);
        if (val != null) {
            return JSON.serialize(val);
        }
        return null;
    }
}

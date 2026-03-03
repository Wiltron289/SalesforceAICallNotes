@isTest
private class AICallNoteServiceTest {

    /** Full structured payload — every section populated. */
    @isTest
    static void testCreateCallNote_FullPayload() {
        String jsonBody = buildFullPayload();

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ai-call-notes';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AICallNoteService.CallNoteResponse res = AICallNoteService.createCallNote();
        Test.stopTest();

        System.assert(res.success, 'Expected success but got: ' + res.message);
        System.assertNotEquals(null, res.recordId);

        AI_Call_Note__c note = [
            SELECT Customer_Profile__c, Topics_Discussed__c, Main_Challenges__c,
                   Overall_Tone__c, Deal_Momentum__c, Transcript_Partial__c,
                   Company_Size__c, Industry__c, Budget_Signals__c, Timeline_Signals__c,
                   Current_Tools__c, Pain_Points__c, Stakeholders__c,
                   Pricing_Discussion__c, Implementation_Onboarding__c,
                   Product_Areas_Discussed__c, Feature_Questions__c, Integration_Topics__c,
                   Risks_Or_Objections__c, Agreed_Next_Steps__c, Action_Items_JSON__c,
                   Raw_Payload__c
            FROM AI_Call_Note__c
            WHERE Id = :res.recordId
        ];

        // call_summary scalars
        System.assertEquals('Mid-market SaaS company evaluating CRM migration', note.Customer_Profile__c);
        System.assertEquals('CRM migration, pricing, timeline', note.Topics_Discussed__c);
        System.assertEquals('Data migration complexity, user adoption', note.Main_Challenges__c);
        System.assertEquals('Cautiously optimistic', note.Overall_Tone__c);
        System.assertEquals('Medium — needs internal approval', note.Deal_Momentum__c);
        System.assertEquals(false, note.Transcript_Partial__c);

        // customer_context scalars
        System.assertEquals('200-500', note.Company_Size__c);
        System.assertEquals('Financial Services', note.Industry__c);
        System.assertEquals('Approved Q3 budget for tooling', note.Budget_Signals__c);
        System.assertEquals('Go-live by September', note.Timeline_Signals__c);

        // customer_context arrays — stored as JSON
        System.assert(note.Current_Tools__c.contains('HubSpot'));
        System.assert(note.Pain_Points__c.contains('Manual data entry'));
        System.assert(note.Stakeholders__c.contains('VP of Sales'));

        // key_discussion_points
        System.assertEquals('Standard tier vs. Enterprise', note.Pricing_Discussion__c);
        System.assertEquals('2-week onboarding program', note.Implementation_Onboarding__c);
        System.assert(note.Product_Areas_Discussed__c.contains('Reporting'));
        System.assert(note.Feature_Questions__c.contains('custom dashboards'));
        System.assert(note.Integration_Topics__c.contains('Slack'));

        // top-level arrays
        System.assert(note.Risks_Or_Objections__c.contains('budget freeze'));
        System.assert(note.Agreed_Next_Steps__c.contains('Send proposal'));
        System.assert(note.Action_Items_JSON__c.contains('Prepare ROI deck'));

        // Raw_Payload__c always captured
        System.assertNotEquals(null, note.Raw_Payload__c);
    }

    /** Partial payload — only call_summary provided. */
    @isTest
    static void testCreateCallNote_PartialPayload() {
        Map<String, Object> body = new Map<String, Object>{
            'call_summary' => new Map<String, Object>{
                'customer_profile' => 'Enterprise prospect',
                'overall_tone' => 'Positive',
                'transcript_partial' => true
            }
        };
        String jsonBody = JSON.serialize(body);

        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ai-call-notes';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf(jsonBody);
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AICallNoteService.CallNoteResponse res = AICallNoteService.createCallNote();
        Test.stopTest();

        System.assert(res.success, 'Expected success but got: ' + res.message);

        AI_Call_Note__c note = [
            SELECT Customer_Profile__c, Overall_Tone__c, Transcript_Partial__c,
                   Company_Size__c, Action_Items_JSON__c
            FROM AI_Call_Note__c
            WHERE Id = :res.recordId
        ];
        System.assertEquals('Enterprise prospect', note.Customer_Profile__c);
        System.assertEquals('Positive', note.Overall_Tone__c);
        System.assertEquals(true, note.Transcript_Partial__c);
        System.assertEquals(null, note.Company_Size__c);
        System.assertEquals(null, note.Action_Items_JSON__c);
    }

    /** Empty object — should still succeed and create a record. */
    @isTest
    static void testCreateCallNote_EmptyPayload() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ai-call-notes';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('{}');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AICallNoteService.CallNoteResponse res = AICallNoteService.createCallNote();
        Test.stopTest();

        System.assert(res.success, 'Expected success for empty object but got: ' + res.message);
        System.assertNotEquals(null, res.recordId);
    }

    /** Invalid JSON — should return 400. */
    @isTest
    static void testCreateCallNote_InvalidPayload() {
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/ai-call-notes';
        req.httpMethod = 'POST';
        req.requestBody = Blob.valueOf('not valid json!!!');
        RestContext.request = req;
        RestContext.response = new RestResponse();

        Test.startTest();
        AICallNoteService.CallNoteResponse res = AICallNoteService.createCallNote();
        Test.stopTest();

        System.assert(!res.success, 'Should have failed on bad JSON');
        System.assertEquals(400, RestContext.response.statusCode);
    }

    // --- Test data builder ---

    private static String buildFullPayload() {
        Map<String, Object> body = new Map<String, Object>();

        body.put('call_summary', new Map<String, Object>{
            'customer_profile' => 'Mid-market SaaS company evaluating CRM migration',
            'topics_discussed' => 'CRM migration, pricing, timeline',
            'main_challenges' => 'Data migration complexity, user adoption',
            'overall_tone' => 'Cautiously optimistic',
            'deal_momentum' => 'Medium — needs internal approval',
            'transcript_partial' => false
        });

        body.put('customer_context', new Map<String, Object>{
            'company_size' => '200-500',
            'industry' => 'Financial Services',
            'current_tools' => new List<String>{ 'HubSpot', 'Jira', 'Slack' },
            'pain_points' => new List<String>{ 'Manual data entry', 'No unified view' },
            'budget_signals' => 'Approved Q3 budget for tooling',
            'timeline_signals' => 'Go-live by September',
            'stakeholders' => new List<String>{ 'VP of Sales', 'CTO', 'RevOps Manager' }
        });

        body.put('key_discussion_points', new Map<String, Object>{
            'product_areas_discussed' => new List<String>{ 'Reporting', 'Automations' },
            'feature_questions' => new List<String>{ 'Does it support custom dashboards?', 'API rate limits?' },
            'pricing_discussion' => 'Standard tier vs. Enterprise',
            'integration_topics' => new List<String>{ 'Slack', 'Jira' },
            'implementation_onboarding' => '2-week onboarding program'
        });

        body.put('risks_or_objections', new List<String>{
            'Potential budget freeze in Q4',
            'Competing evaluation with Competitor X'
        });

        body.put('agreed_next_steps', new List<Object>{
            new Map<String, Object>{ 'action' => 'Send proposal', 'owner' => 'AE', 'timing' => 'By Friday' },
            new Map<String, Object>{ 'action' => 'Schedule technical deep-dive', 'owner' => 'SE', 'timing' => 'Next week' }
        });

        body.put('action_items', new List<Object>{
            new Map<String, Object>{ 'task' => 'Prepare ROI deck', 'owner' => 'AE', 'timing' => 'Before next call' },
            new Map<String, Object>{ 'task' => 'Share API docs', 'owner' => 'SE', 'timing' => 'Tomorrow' }
        });

        return JSON.serialize(body);
    }
}

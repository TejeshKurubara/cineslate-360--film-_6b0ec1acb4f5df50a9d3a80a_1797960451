/**
 * @description Unit tests verifying BCC-only Messaging.SingleEmailMessage execution,
 *              exception surfacing on invalid recipients, and defensive null guards.
 */
@IsTest(SeeAllData=false)
private class CallSheetBccSenderTest {
    @IsTest
    static void testBccOnlyEmailExecutionAndDefensiveGuards() {
        System.assertEquals(0, CallSheetBccSender.sendBccEmails(null).size());

        CallSheetBccSender.EmailBatchRequest emptyReq = new CallSheetBccSender.EmailBatchRequest();
        emptyReq.bccAddresses = new List<String>();
        emptyReq.emailSubject = 'Empty';
        emptyReq.emailBody = 'Body';
        List<CallSheetBccSender.EmailBatchResult> emptyRes = CallSheetBccSender.sendBccEmails(
            new List<CallSheetBccSender.EmailBatchRequest>{ null, emptyReq }
        );
        System.assertEquals(false, emptyRes[0].isSuccess);
        System.assertEquals(false, emptyRes[1].isSuccess);

        CallSheetBccSender.EmailBatchRequest validReq = new CallSheetBccSender.EmailBatchRequest();
        validReq.bccAddresses = new List<String>{ 'crew1@testfilm.org', 'crew2@testfilm.org' };
        validReq.emailSubject = '[TEST] Call Sheet';
        validReq.emailBody = 'Call Time 07:00 AM';

        Test.startTest();
        List<CallSheetBccSender.EmailBatchResult> res = CallSheetBccSender.sendBccEmails(
            new List<CallSheetBccSender.EmailBatchRequest>{ validReq }
        );
        Integer invocations = Limits.getEmailInvocations();
        Test.stopTest();

        System.assertEquals(1, invocations, 'Exactly one BCC-only email invocation must execute');
        System.assertEquals(true, res[0].isSuccess);
        System.assertEquals(2, res[0].recipientCount);

        CallSheetBccSender.EmailBatchRequest badReq = new CallSheetBccSender.EmailBatchRequest();
        badReq.bccAddresses = new List<String>{ 'not-an-email' };
        badReq.emailSubject = 'Bad';
        badReq.emailBody = 'Bad';
        Boolean threwFault = false;
        try {
            CallSheetBccSender.sendBccEmails(new List<CallSheetBccSender.EmailBatchRequest>{ badReq });
        } catch (CalloutException ce) {
            threwFault = true;
            System.assert(ce.getMessage().contains('Call-Sheet BCC Dispatch Failed'));
        }
        System.assertEquals(true, threwFault, 'Invalid address must throw so Flow fault connector fires');
    }
}

/**
 * @description Bulk-safe BCC-only email invocable helper for Deliverable #4 Flows.
 *
 * Rationale:
 * Salesforce standard Flow action `emailSimple` throws a "Zero Recipients For Email Action"
 * error when `emailAddresses` / `recipientId` are omitted and only `bccRecipientAddressCollection`
 * is provided. Furthermore, `Messaging.SingleEmailMessage.setBccAddresses(...)` enforces a 25-BCC
 * recipient maximum per individual email object. This helper automatically chunks any incoming
 * recipient list into <= 25 BCC addresses per `SingleEmailMessage` and dispatches them cleanly
 * without exposing crew email addresses or sending dummy `To` copies.
 */
public with sharing class CallSheetBccSender {
    private static final Integer MAX_APEX_BCC_PER_EMAIL = 25;

    public class EmailBatchRequest {
        @InvocableVariable(label='BCC Recipient Addresses' required=true)
        public List<String> bccAddresses;

        @InvocableVariable(label='Email Subject' required=true)
        public String emailSubject;

        @InvocableVariable(label='Email Body (Plain Text)' required=true)
        public String emailBody;
    }

    public class EmailBatchResult {
        @InvocableVariable(label='Is Success')
        public Boolean isSuccess;

        @InvocableVariable(label='Dispatched Recipient Count')
        public Integer recipientCount;

        @InvocableVariable(label='Error Message')
        public String errorMessage;
    }

    @InvocableMethod(
        label='Send Call-Sheet BCC Email'
        description='Sends call-sheet notifications placing all verified recipients strictly in BCC (chunked safely per Apex 25-BCC limit).'
    )
    public static List<EmailBatchResult> sendBccEmails(List<EmailBatchRequest> requests) {
        List<EmailBatchResult> results = new List<EmailBatchResult>();
        if (requests == null || requests.isEmpty()) {
            return results;
        }

        List<Messaging.SingleEmailMessage> messages = new List<Messaging.SingleEmailMessage>();
        List<Integer> requestIndexes = new List<Integer>();
        List<Integer> chunkSizes = new List<Integer>();

        for (Integer i = 0; i < requests.size(); i++) {
            EmailBatchResult res = new EmailBatchResult();
            res.isSuccess = false;
            res.recipientCount = 0;
            results.add(res);

            EmailBatchRequest req = requests[i];
            if (req == null || req.bccAddresses == null || req.bccAddresses.isEmpty()) {
                res.errorMessage = 'No BCC recipients supplied';
                continue;
            }

            for (Integer startIdx = 0; startIdx < req.bccAddresses.size(); startIdx += MAX_APEX_BCC_PER_EMAIL) {
                Integer endIdx = Math.min(startIdx + MAX_APEX_BCC_PER_EMAIL, req.bccAddresses.size());
                List<String> chunk = new List<String>();
                for (Integer k = startIdx; k < endIdx; k++) {
                    chunk.add(req.bccAddresses[k]);
                }
                Messaging.SingleEmailMessage msg = new Messaging.SingleEmailMessage();
                msg.setBccAddresses(chunk);
                msg.setSubject(req.emailSubject);
                msg.setPlainTextBody(req.emailBody);
                msg.setSaveAsActivity(false);
                messages.add(msg);
                requestIndexes.add(i);
                chunkSizes.add(chunk.size());
            }
        }

        if (messages.isEmpty()) {
            return results;
        }

        List<Messaging.SendEmailResult> sendResults = Messaging.sendEmail(messages, false);
        String firstFailureMessage = null;

        for (Integer j = 0; j < sendResults.size(); j++) {
            Integer reqIdx = requestIndexes[j];
            Messaging.SendEmailResult sr = sendResults[j];
            if (sr.isSuccess()) {
                results[reqIdx].isSuccess = true;
                results[reqIdx].recipientCount += chunkSizes[j];
            } else {
                results[reqIdx].isSuccess = false;
                String err = (sr.getErrors() != null && !sr.getErrors().isEmpty())
                    ? sr.getErrors()[0].getMessage()
                    : 'Unknown email send error';
                results[reqIdx].errorMessage = err;
                if (firstFailureMessage == null) {
                    firstFailureMessage = err;
                }
            }
        }

        if (firstFailureMessage != null) {
            throw new CalloutException('Call-Sheet BCC Dispatch Failed: ' + firstFailureMessage);
        }

        return results;
    }
}

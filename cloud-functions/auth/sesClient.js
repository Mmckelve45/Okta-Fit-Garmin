const { SESClient, SendEmailCommand } = require("@aws-sdk/client-ses");

const sesClient = new SESClient({
  region: process.env.AWS_SES_REGION || "us-east-1",
  credentials: {
    accessKeyId: process.env.AWS_SES_ACCESS_KEY_ID,
    secretAccessKey: process.env.AWS_SES_SECRET_ACCESS_KEY,
  },
});

const FROM_EMAIL = process.env.SES_FROM_EMAIL || "noreply@okta.com";

/**
 * Send a branded verification email with a 6-digit code.
 */
async function sendVerificationEmail(email, code) {
  const htmlBody = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
</head>
<body style="margin:0;padding:0;background-color:#1a1a1a;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif;">
  <table width="100%" cellpadding="0" cellspacing="0" style="background-color:#1a1a1a;padding:40px 20px;">
    <tr>
      <td align="center">
        <table width="400" cellpadding="0" cellspacing="0" style="background-color:#2a2a2a;border-radius:12px;overflow:hidden;">
          <tr>
            <td style="padding:32px 32px 24px;text-align:center;">
              <h1 style="margin:0 0 8px;color:#ffffff;font-size:24px;font-weight:700;">OktaFit</h1>
              <p style="margin:0;color:#999999;font-size:14px;">Verify your email to get started</p>
            </td>
          </tr>
          <tr>
            <td style="padding:0 32px 32px;text-align:center;">
              <div style="background-color:#333333;border-radius:8px;padding:24px;margin-bottom:24px;">
                <p style="margin:0 0 12px;color:#cccccc;font-size:14px;">Your verification code:</p>
                <div style="font-size:36px;font-weight:700;letter-spacing:8px;color:#ffffff;font-family:monospace;">${code}</div>
              </div>
              <p style="margin:0;color:#999999;font-size:13px;">This code expires in 5 minutes.<br>If you didn't request this, you can safely ignore this email.</p>
            </td>
          </tr>
        </table>
      </td>
    </tr>
  </table>
</body>
</html>`;

  const command = new SendEmailCommand({
    Source: FROM_EMAIL,
    Destination: { ToAddresses: [email] },
    Message: {
      Subject: { Data: "Your OktaFit Verification Code", Charset: "UTF-8" },
      Body: {
        Html: { Data: htmlBody, Charset: "UTF-8" },
        Text: { Data: `Your OktaFit verification code is: ${code}\n\nThis code expires in 5 minutes.`, Charset: "UTF-8" },
      },
    },
  });

  await sesClient.send(command);
}

module.exports = { sendVerificationEmail };

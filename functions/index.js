const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

// Configure these secrets securely via Firebase CLI:
// firebase functions:secrets:set SMTP_USER
// firebase functions:secrets:set SMTP_PASS
// firebase functions:secrets:set SMTP_HOST (optional, defaults to smtp.gmail.com)
const smtpUser = defineSecret("SMTP_USER");
const smtpPass = defineSecret("SMTP_PASS");

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

exports.sendSosEmail = onCall(
  {
    secrets: [smtpUser, smtpPass],
    region: "us-central1",
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError(
        "unauthenticated",
        "You must be signed in to send an SOS alert."
      );
    }

    const data = request.data || {};
    const recipients = Array.isArray(data.recipients)
      ? data.recipients.filter((e) => typeof e === "string" && EMAIL_REGEX.test(e.trim()))
      : [];

    if (recipients.length === 0) {
      throw new HttpsError(
        "invalid-argument",
        "At least one valid emergency contact email is required."
      );
    }

    const userName = String(data.userName || "AuraSafe User");
    const userPhone = String(data.userPhone || "Not provided");
    const alertType = String(data.alertType || "Manual SOS");
    const timestamp = String(data.timestamp || new Date().toISOString());
    const latitude = data.latitude != null ? Number(data.latitude).toFixed(6) : "Unavailable";
    const longitude = data.longitude != null ? Number(data.longitude).toFixed(6) : "Unavailable";
    const mapsUrl = data.mapsUrl ? String(data.mapsUrl) : "Location unavailable";
    const message = String(
      data.message || `${userName} triggered an emergency SOS alert.`
    );

    const subject = "EMERGENCY SOS ALERT - IMMEDIATE ATTENTION REQUIRED";

    const textBody = [
      "EMERGENCY SOS ALERT - IMMEDIATE ATTENTION REQUIRED",
      "==================================================",
      `User Name: ${userName}`,
      `Phone Number: ${userPhone}`,
      `Emergency Alert Type: ${alertType}`,
      `Date & Time: ${timestamp}`,
      `GPS Coordinates: ${latitude}, ${longitude}`,
      `Google Maps Location: ${mapsUrl}`,
      "",
      "Emergency Message:",
      message,
      "",
      "Please try contacting them immediately or reach out to local emergency services.",
    ].join("\n");

    const htmlBody = `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; border: 2px solid #D32F2F; border-radius: 12px; overflow: hidden;">
        <div style="background-color: #D32F2F; color: #ffffff; padding: 18px 24px;">
          <h2 style="margin: 0;">EMERGENCY SOS ALERT</h2>
          <p style="margin: 4px 0 0; font-size: 14px;">IMMEDIATE ATTENTION REQUIRED</p>
        </div>
        <div style="padding: 20px 24px; color: #1F1235; background-color: #ffffff;">
          <p style="font-size: 15px; line-height: 1.5;">${message}</p>
          <table style="width: 100%; border-collapse: collapse; margin-top: 12px;">
            <tr><td style="padding: 6px 0; font-weight: bold;">User Name:</td><td>${userName}</td></tr>
            <tr><td style="padding: 6px 0; font-weight: bold;">Phone:</td><td>${userPhone}</td></tr>
            <tr><td style="padding: 6px 0; font-weight: bold;">Alert Type:</td><td>${alertType}</td></tr>
            <tr><td style="padding: 6px 0; font-weight: bold;">Date & Time:</td><td>${timestamp}</td></tr>
            <tr><td style="padding: 6px 0; font-weight: bold;">GPS Coordinates:</td><td>${latitude}, ${longitude}</td></tr>
          </table>
          ${
            data.mapsUrl
              ? `<div style="margin-top: 20px;">
                  <a href="${mapsUrl}" style="display: inline-block; background-color: #4A148C; color: #ffffff; text-decoration: none; padding: 12px 20px; border-radius: 8px; font-weight: bold;">
                    View Live Location on Google Maps
                  </a>
                </div>`
              : ""
          }
        </div>
      </div>
    `;

    const transporter = nodemailer.createTransport({
      host: process.env.SMTP_HOST || "smtp.gmail.com",
      port: Number(process.env.SMTP_PORT || 465),
      secure: true,
      auth: {
        user: smtpUser.value(),
        pass: smtpPass.value(),
      },
    });

    await transporter.sendMail({
      from: `"AuraSafe SOS" <${smtpUser.value()}>`,
      to: recipients.join(", "),
      subject,
      text: textBody,
      html: htmlBody,
    });

    return {
      success: true,
      recipientCount: recipients.length,
    };
  }
);

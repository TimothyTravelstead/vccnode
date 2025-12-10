const nodemailer = require('nodemailer');

let transporter = null;

function initEmail() {
  if (!process.env.SMTP_HOST) {
    console.warn('Email not configured - SMTP_HOST not set');
    return;
  }

  transporter = nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: process.env.SMTP_PORT || 587,
    secure: process.env.SMTP_SECURE === 'true',
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASSWORD
    }
  });
}

async function sendEmail({ to, subject, text, html }) {
  if (!transporter) {
    console.warn('Email not sent - transporter not configured');
    return null;
  }

  const mailOptions = {
    from: process.env.SMTP_FROM || process.env.SMTP_USER,
    to,
    subject,
    text,
    html
  };

  return transporter.sendMail(mailOptions);
}

module.exports = { initEmail, sendEmail };

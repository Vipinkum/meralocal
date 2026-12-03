<?php

return [
    'otp' => [
        // "testing": a fixed code from env is accepted (blocked in production).
        // "sms": a random code is generated; wire your SMS provider in OtpService::deliver().
        'mode' => env('OTP_MODE', 'testing'),
        'testing_code' => env('OTP_TESTING_CODE', '123456'),
        'ttl_minutes' => 10,
        'max_attempts' => 5,
    ],

    // Language codes the apps can pick: Hindi, English, Braj, Haryanvi, Urdu, Punjabi.
    'languages' => ['hi', 'en', 'braj', 'hr', 'ur', 'pa'],
];

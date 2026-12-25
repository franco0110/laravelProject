<?php

use Laravel\Fortify\Features;

beforeEach(function () {
    $this->skipUnlessFortifyHas(Features::registration());
});

test('registration screen can be rendered', function () {
    $response = $this->get(route('register'));

    $response->assertOk();
});

test('new users can register', function () {
    $response = $this->post(route('register.store'), [
        'name' => 'Test User',
        'email' => 'test@example.com',
        'password' => 'password',
        'password_confirmation' => 'password',
    ]);

    $this->assertAuthenticated();
    $response->assertRedirect(route('dashboard', absolute: false));
});

test('registration can be disabled through environment configuration', function () {
    $previousGetenv = getenv('ALLOW_REGISTRATION');
    $hadEnv = array_key_exists('ALLOW_REGISTRATION', $_ENV);
    $previousEnv = $_ENV['ALLOW_REGISTRATION'] ?? null;
    $hadServer = array_key_exists('ALLOW_REGISTRATION', $_SERVER);
    $previousServer = $_SERVER['ALLOW_REGISTRATION'] ?? null;

    putenv('ALLOW_REGISTRATION=false');
    $_ENV['ALLOW_REGISTRATION'] = 'false';
    $_SERVER['ALLOW_REGISTRATION'] = 'false';

    try {
        $fortifyConfig = require config_path('fortify.php');
        expect($fortifyConfig['features'])->not->toContain(Features::registration());
    } finally {
        $previousGetenv === false
            ? putenv('ALLOW_REGISTRATION')
            : putenv("ALLOW_REGISTRATION=$previousGetenv");

        if ($hadEnv) {
            $_ENV['ALLOW_REGISTRATION'] = $previousEnv;
        } else {
            unset($_ENV['ALLOW_REGISTRATION']);
        }

        if ($hadServer) {
            $_SERVER['ALLOW_REGISTRATION'] = $previousServer;
        } else {
            unset($_SERVER['ALLOW_REGISTRATION']);
        }
    }
});

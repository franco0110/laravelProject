<?php

use App\Models\User;
use Illuminate\Support\Facades\Gate;

test('Horizon access requires a configured operator email', function () {
    $operator = User::factory()->create(['email' => 'operator@example.com']);
    $otherUser = User::factory()->create();

    config(['horizon.admin_emails' => []]);
    expect(Gate::forUser($operator)->allows('viewHorizon'))->toBeFalse();

    config(['horizon.admin_emails' => ['operator@example.com']]);
    expect(Gate::forUser($operator)->allows('viewHorizon'))->toBeTrue()
        ->and(Gate::forUser($otherUser)->allows('viewHorizon'))->toBeFalse();
});

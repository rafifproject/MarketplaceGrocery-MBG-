<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class BuyerSeeder extends Seeder
{
    public function run(): void
    {
        $buyers = [
            ['name' => 'Rafif Runtung', 'username' => 'rafifruntung', 'email' => 'rafifruntung@gmail.com', 'phone' => '081234567801'],
            ['name' => 'Kayla Aulia', 'username' => 'kaylaaulia', 'email' => 'kaylaaulia@gmail.com', 'phone' => '081234567802'],
            ['name' => 'Azizah Putri', 'username' => 'azizahputri', 'email' => 'azizahputri@gmail.com', 'phone' => '081234567803'],
            ['name' => 'Azwa Az-Zahra', 'username' => 'azwaazzahra', 'email' => 'azwaazzahra@gmail.com', 'phone' => '081234567804'],
            ['name' => 'Fatma Nuraqyun', 'username' => 'fatmanuraqyun', 'email' => 'fatmanuraqyun@gmail.com', 'phone' => '081234567805'],
        ];

        foreach ($buyers as $buyer) {
            User::updateOrCreate(
                ['email' => $buyer['email']],
                [
                    'name' => $buyer['name'],
                    'username' => $buyer['username'],
                    'phone' => $buyer['phone'],
                    'password' => Hash::make('password'),
                    'transaction_pin' => Hash::make('666666'),
                    'role' => 'pembeli',
                    'is_active' => true,
                ]
            );
        }
    }
}

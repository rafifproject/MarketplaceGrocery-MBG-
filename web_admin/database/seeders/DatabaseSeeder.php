<?php

namespace Database\Seeders;

use App\Models\Category;
use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@marketplace.test'],
            [
                'name' => 'Super Admin',
                'password' => Hash::make('password'),
                'role' => 'admin',
                'is_active' => true,
            ]
        );

        $categories = [
            ['name' => 'Daging', 'slug' => 'daging'],
            ['name' => 'Frozen', 'slug' => 'frozen'],
            ['name' => 'Sayur & Buah', 'slug' => 'sayur-buah'],
            ['name' => 'Seafood', 'slug' => 'seafood'],
            ['name' => 'Sembako', 'slug' => 'sembako'],
        ];

        foreach ($categories as $category) {
            Category::updateOrCreate(
                ['slug' => $category['slug']],
                ['name' => $category['name']]
            );
        }
    }
}

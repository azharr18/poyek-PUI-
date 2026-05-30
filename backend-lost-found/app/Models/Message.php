<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use App\Models\User; // Tambahkan ini

class Message extends Model
{
    protected $fillable = ['sender_id', 'receiver_id', 'message'];

    // Relasi untuk mengambil data pengirim
    public function sender() {
        return $this->belongsTo(User::class, 'sender_id');
    }

    // Relasi untuk mengambil data penerima
    public function receiver() {
        return $this->belongsTo(User::class, 'receiver_id');
    }
}
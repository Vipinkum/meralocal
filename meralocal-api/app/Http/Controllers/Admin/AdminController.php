<?php

namespace App\Http\Controllers\Admin;

use App\Http\Controllers\Controller;
use App\Models\Booking;
use App\Models\Category;
use App\Models\User;
use App\Models\Village;
use App\Models\WorkerProfile;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\View\View;

class AdminController extends Controller
{
    public function showLogin(): View
    {
        return view('admin.login');
    }

    public function login(Request $request): RedirectResponse
    {
        $credentials = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        if (! Auth::attempt($credentials + ['role' => 'admin'], $request->boolean('remember'))) {
            return back()->withErrors(['email' => 'Wrong email or password.'])->onlyInput('email');
        }

        $request->session()->regenerate();

        return redirect()->intended(route('admin.dashboard'));
    }

    public function logout(Request $request): RedirectResponse
    {
        Auth::logout();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('login');
    }

    public function dashboard(): View
    {
        return view('admin.dashboard', [
            'customers' => User::where('role', 'customer')->count(),
            'workers' => User::where('role', 'worker')->count(),
            'pendingWorkers' => WorkerProfile::where('verification_status', 'pending')->count(),
            'bookingsByStatus' => Booking::selectRaw('status, count(*) as total')->groupBy('status')->pluck('total', 'status'),
            'latestBookings' => Booking::with(['customer', 'items.category'])->latest()->limit(8)->get(),
        ]);
    }

    public function workers(Request $request): View
    {
        $status = $request->query('status', 'pending');

        $profiles = WorkerProfile::with(['user', 'village', 'categories'])
            ->when($status !== 'all', fn ($q) => $q->where('verification_status', $status))
            ->latest()
            ->paginate(20)
            ->withQueryString();

        return view('admin.workers', compact('profiles', 'status'));
    }

    public function verifyWorker(WorkerProfile $profile): RedirectResponse
    {
        $profile->update(['verification_status' => 'verified']);

        return back()->with('status', 'Worker verified.');
    }

    public function rejectWorker(WorkerProfile $profile): RedirectResponse
    {
        $profile->update(['verification_status' => 'rejected']);

        return back()->with('status', 'Worker rejected.');
    }

    public function bookings(Request $request): View
    {
        $status = $request->query('status', 'all');

        $bookings = Booking::with(['customer', 'village', 'items.category', 'workers'])
            ->when($status !== 'all', fn ($q) => $q->where('status', $status))
            ->latest()
            ->paginate(20)
            ->withQueryString();

        return view('admin.bookings', compact('bookings', 'status'));
    }

    public function catalog(): View
    {
        return view('admin.catalog', [
            'categories' => Category::orderBy('sort_order')->get(),
            'villages' => Village::orderBy('name_en')->get(),
        ]);
    }

    public function updateCategory(Request $request, Category $category): RedirectResponse
    {
        $data = $request->validate([
            'default_daily_rate' => ['required', 'integer', 'between:0,10000'],
        ]);

        $category->update($data + ['is_active' => $request->boolean('is_active')]);

        return back()->with('status', 'Category updated.');
    }

    public function storeVillage(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'name_en' => ['required', 'string', 'max:100'],
            'name_hi' => ['required', 'string', 'max:100'],
        ]);

        Village::create($data);

        return back()->with('status', 'Village added.');
    }
}

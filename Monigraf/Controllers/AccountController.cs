
using System.Security.Claims;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Mvc;
using ProformaPrint.Data;
using ProformaPrint.Repository;

namespace ProformaPrint.Controllers;

public class AccountController(AppRepository repo) : Controller
{
    [HttpGet]
    public IActionResult Login()
    {
        return View();
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public async Task<IActionResult> Login(string correo, string password)
    {
        var u = repo.FindUser(correo);

        if (u is null || u.Value.Hash != password)
        {
            ViewBag.Error = "Correo o contraseña incorrectos.";
            return View();
        }

        var claims = new List<Claim>
        {
            new(ClaimTypes.NameIdentifier, u.Value.Id.ToString()),
            new(ClaimTypes.Name, u.Value.Name),
            new(ClaimTypes.Email, u.Value.Email),
            new(ClaimTypes.Role, u.Value.Role)
        };

        var identity = new ClaimsIdentity(
            claims,
            CookieAuthenticationDefaults.AuthenticationScheme
        );

        await HttpContext.SignInAsync(
            CookieAuthenticationDefaults.AuthenticationScheme,
            new ClaimsPrincipal(identity)
        );

        return RedirectToAction("Index", "Home");
    }

    public async Task<IActionResult> Logout()
    {
        await HttpContext.SignOutAsync();
        return RedirectToAction("Login");
    }

    public IActionResult Denied()
    {
        return Content("No tienes permisos para acceder a esta sección.");
    }
}

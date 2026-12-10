
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using ProformaPrint.Repository;
using ProformaPrint.Models;

namespace ProformaPrint.Controllers;

[Authorize]
public class ClientesController(AppRepository repo) : Controller
{
    public IActionResult Index(string? buscar, bool activo = true)
    {
        ViewBag.Activo = activo;
        ViewBag.Buscar = buscar;

        return View(repo.Clients(buscar, activo));
    }

    [HttpGet]
    public IActionResult Editar(int id)
    {
        var cliente = repo.Client(id);

        if (cliente == null)
        {
            TempData["Error"] = "No se encontró el cliente.";
            return RedirectToAction("Index");
        }

        return View(cliente);
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Guardar(Cliente x)
    {
        if (string.IsNullOrWhiteSpace(x.RazonSocial))
        {
            TempData["Error"] = "La razón social es obligatoria.";

            return RedirectToAction(
                x.ClienteId > 0 ? "Editar" : "Index",
                x.ClienteId > 0 ? new { id = x.ClienteId } : null
            );
        }

        if (x.ClienteId > 0 && repo.Client(x.ClienteId) == null)
        {
            TempData["Error"] = "El cliente no existe.";
            return RedirectToAction("Index");
        }

        try
        {
            repo.SaveClient(x);

            TempData["Ok"] = x.ClienteId > 0
                ? "Cliente actualizado correctamente."
                : "Cliente registrado correctamente.";

            return RedirectToAction("Index");
        }
        catch (SqlException ex) when (ex.Number == 50003)
        {
            TempData["Error"] = "Este RUC ya se encuentra registrado.";

            if (x.ClienteId > 0)
            {
                return RedirectToAction("Editar", new { id = x.ClienteId });
            }

            return RedirectToAction("Index");
        }
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Desactivar(int id)
    {
        var cliente = repo.Client(id);

        if (cliente == null)
        {
            TempData["Error"] = "No se encontró el cliente.";
            return RedirectToAction("Index");
        }

        repo.DeactivateClient(id);

        TempData["Ok"] = "Cliente desactivado correctamente.";

        return RedirectToAction("Index");
    }

    [HttpPost]
    [ValidateAntiForgeryToken]
    public IActionResult Reactivar(int id)
    {
        repo.ReactivateClient(id);

        TempData["Ok"] = "Cliente reactivado correctamente.";

        return RedirectToAction("Index", new { activo = false });
    }
}

using Microsoft.AspNetCore.Authorization; using Microsoft.AspNetCore.Mvc; using ProformaPrint.Data; using ProformaPrint.Repository;
namespace ProformaPrint.Controllers;
[Authorize] public class HomeController(AppRepository repo):Controller {
 public IActionResult Index(){ViewBag.Cotizaciones=repo.Quotes().Count; ViewBag.Clientes=repo.Clients().Count; ViewBag.Facturas=repo.Invoices().Count; return View();}
}

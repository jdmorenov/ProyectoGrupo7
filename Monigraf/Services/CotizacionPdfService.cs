using ProformaPrint.Models;
using QuestPDF.Fluent;
using QuestPDF.Helpers;
using QuestPDF.Infrastructure;

namespace ProformaPrint.Services;

public class CotizacionPdfService(IWebHostEnvironment environment)
{
    public byte[] Generar(Cotizacion cotizacion)
    {
        QuestPDF.Settings.License = LicenseType.Community;
        var logoPath = Path.Combine(environment.WebRootPath, "images", "logo-monigraf.png");
        var logo = File.Exists(logoPath) ? File.ReadAllBytes(logoPath) : Array.Empty<byte>();

        return Document.Create(document =>
        {
            document.Page(page =>
            {
                page.Size(PageSizes.A4);
                page.MarginHorizontal(1.35f, Unit.Centimetre);
                page.MarginTop(0.8f, Unit.Centimetre);
                page.MarginBottom(1.7f, Unit.Centimetre);
                page.DefaultTextStyle(x => x.FontSize(9).FontFamily("Arial"));

                page.Header().Column(header =>
                {
                    header.Item().Row(row =>
                    {
                        row.RelativeItem(1.2f).Column(col =>
                        {
                            if (logo.Length > 0)
                                col.Item().Height(2.25f, Unit.Centimetre).Image(logo).FitArea();
                            col.Item().PaddingLeft(0.7f, Unit.Centimetre)
                                .Text("Publicidad e Impresiones en General").FontSize(8).Bold();
                        });
                        row.RelativeItem().PaddingTop(0.45f, Unit.Centimetre).Column(col =>
                        {
                            col.Item().AlignRight().Text("FORMATOS PLANOS Y CONTINUOS").Bold().FontSize(8);
                            col.Item().AlignRight().Text("• Hojas y Sobres Membretados").FontSize(8);
                            col.Item().AlignRight().Text("• Tarjetas, Sticker, Afiches y trípticos").FontSize(8);
                            col.Item().AlignRight().Text("• Cajas y otros").FontSize(8);
                        });
                    });
                    header.Item().PaddingTop(0.15f, Unit.Centimetre).LineHorizontal(0.7f).LineColor(Colors.Grey.Lighten1);
                });

                page.Content().PaddingTop(0.35f, Unit.Centimetre).Column(content =>
                {
                    content.Spacing(8);
                    content.Item().Row(row =>
                    {
                        row.RelativeItem().Column(col =>
                        {
                            col.Item().Text("SR(ES)").Bold();
                            col.Item().Text(cotizacion.RazonSocial.ToUpper()).Bold();
                            if (!string.IsNullOrWhiteSpace(cotizacion.DirigidoA) || !string.IsNullOrWhiteSpace(cotizacion.Contacto))
                            {
                                col.Item().PaddingTop(8).Text("ATTE.:");
                                col.Item().Text(cotizacion.DirigidoA ?? cotizacion.Contacto);
                            }
                        });
                        row.RelativeItem().AlignRight().Column(col =>
                        {
                            col.Item().Text("R.U.C.: 20524674115").Bold();
                            col.Item().PaddingTop(7).Text($"Lima, {cotizacion.FechaEmision:dd/MM/yyyy}");
                            col.Item().PaddingTop(7).Text($"COTIZACIÓN: {cotizacion.Numero}").Bold();
                        });
                    });

                    content.Item().PaddingTop(6).Text("Estimada(o):");
                    content.Item().AlignCenter().Text("Nos es grato dirigirnos a Ustedes para hacerles llegar la siguiente cotización.");

                    content.Item().PaddingTop(4).Table(table =>
                    {
                        table.ColumnsDefinition(columns =>
                        {
                            columns.ConstantColumn(1.45f, Unit.Centimetre);
                            columns.RelativeColumn(4.6f);
                            columns.ConstantColumn(2.0f, Unit.Centimetre);
                            columns.ConstantColumn(2.0f, Unit.Centimetre);
                        });
                        IContainer Cell(IContainer c) => c.Border(0.6f).BorderColor(Colors.Grey.Darken2).Padding(5);
                        table.Header(header =>
                        {
                            header.Cell().Element(Cell).Background(Colors.Grey.Lighten2).AlignCenter().Text("CANT.").Bold();
                            header.Cell().Element(Cell).Background(Colors.Grey.Lighten2).AlignCenter().Text("DESCRIPCIÓN").Bold();
                            header.Cell().Element(Cell).Background(Colors.Grey.Lighten2).AlignCenter().Text("P. UNIT.").Bold();
                            header.Cell().Element(Cell).Background(Colors.Grey.Lighten2).AlignCenter().Text("TOTAL").Bold();
                        });
                        foreach (var line in cotizacion.Lineas)
                        {
                            table.Cell().Element(Cell).AlignCenter().Text($"{line.Cantidad:N2} {line.Unidad}");
                            table.Cell().Element(Cell).Column(col =>
                            {
                                col.Item().Text(line.Descripcion).Bold();
                                if (!string.IsNullOrWhiteSpace(line.Medida)) col.Item().Text($"MEDIDA: {line.Medida}");
                                if (!string.IsNullOrWhiteSpace(line.Material)) col.Item().Text($"MATERIAL: {line.Material}");
                                if (!string.IsNullOrWhiteSpace(line.Impresion)) col.Item().Text($"IMPRESIÓN: {line.Impresion}");
                                if (!string.IsNullOrWhiteSpace(line.Acabados)) col.Item().Text($"ACABADOS: {line.Acabados}");
                            });
                            table.Cell().Element(Cell).AlignRight().Text($"S/ {line.PrecioUnitario:N2}");
                            table.Cell().Element(Cell).AlignRight().Text($"S/ {line.TotalLinea:N2}");
                        }
                    });

                    content.Item().PaddingTop(5).Row(row =>
                    {
                        row.RelativeItem().Column(col =>
                        {
                            col.Item().Text(cotizacion.IncluyeIgv ? "PRECIOS INCLUYEN I.G.V." : "PRECIOS NO INCLUYEN I.G.V.")
                                .FontColor(Colors.Red.Medium).Bold();
                            col.Item().Text($"FORMA DE PAGO: {cotizacion.FormaPago ?? "A coordinar"}")
                                .FontColor(Colors.Red.Medium).Bold();
                            if (!string.IsNullOrWhiteSpace(cotizacion.TiempoEntrega))
                                col.Item().PaddingTop(5).Text($"Tiempo de entrega: {cotizacion.TiempoEntrega}");
                            if (!string.IsNullOrWhiteSpace(cotizacion.Observaciones))
                                col.Item().PaddingTop(5).Text($"Observaciones: {cotizacion.Observaciones}");
                        });
                        row.ConstantItem(5.2f, Unit.Centimetre).Column(col =>
                        {
                            col.Item().AlignRight().Text($"Subtotal: S/ {cotizacion.Subtotal:N2}");
                            col.Item().AlignRight().Text($"IGV: S/ {cotizacion.Igv:N2}");
                            col.Item().PaddingTop(3).AlignRight().Text($"TOTAL: S/ {cotizacion.Total:N2}").Bold().FontSize(11);
                            col.Item().PaddingTop(18).AlignCenter().Text("ATENTAMENTE");
                            col.Item().PaddingTop(17).AlignCenter().LineHorizontal(0.7f);
                            col.Item().AlignCenter().Text("Gerencia").FontSize(8);
                        });
                    });
                });

                page.Footer().Column(footer =>
                {
                    footer.Item().AlignCenter().Text("Jr. General Orbegozo Nº 207 Of. 209 - Breña - Telf.: Oficina 3737-622 / 977573359 / 984145357").FontSize(8).Bold().FontColor(Colors.White);
                    footer.Item().Background(Colors.Blue.Darken3).PaddingVertical(7).PaddingHorizontal(4).AlignCenter()
                        .Text("MONIGRAF E.I.R.L.").FontColor(Colors.White).Bold();
                });
            });
        }).GeneratePdf();
    }
}
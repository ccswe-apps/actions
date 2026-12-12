using Microsoft.AspNetCore.Builder;

var app = WebApplication.Create(args);
app.MapGet("/", () => Fixture.App.Core.Greeting.Text);
app.Run();

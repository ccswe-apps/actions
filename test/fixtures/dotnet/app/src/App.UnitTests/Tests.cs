using Fixture.App.Core;
using NUnit.Framework;

namespace App.UnitTests;

public class Tests
{
    [Test]
    public void Runs() => Assert.That(Greeting.Text, Is.EqualTo("Hello"));
}

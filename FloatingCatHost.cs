// Windows GUI host: runs the existing WPF companion in an in-process
// Windows PowerShell 5.1 runspace. No console or powershell.exe subprocess.
using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;
using System.Windows.Forms;

internal static class FloatingCatHost
{
    [STAThread]
    private static int Main(string[] args)
    {
        int id = 1;
        if (args.Length > 1 || (args.Length == 1 &&
            (!Int32.TryParse(args[0], out id) || id < 1 || id > 4))) return 2;
        string folder = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.Combine(folder, "CatCompanion.ps1");
        try
        {
            if (!File.Exists(script)) throw new FileNotFoundException("Extract the complete companion folder.", script);
            using (Runspace runspace = RunspaceFactory.CreateRunspace())
            {
                runspace.ApartmentState = ApartmentState.STA;
                runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
                runspace.Open();
                using (PowerShell ps = PowerShell.Create())
                {
                    ps.Runspace = runspace;
                    // Scope is this process only; never change machine/user policy.
                    ps.AddCommand("Set-ExecutionPolicy").AddParameter("Scope","Process")
                        .AddParameter("ExecutionPolicy","Bypass").AddParameter("Force");
                    ps.Invoke();
                    if (ps.HadErrors) throw new InvalidOperationException(ps.Streams.Error[0].ToString());
                    ps.Commands.Clear();
                    ps.Streams.Error.Clear();
                    ps.AddCommand(script).AddParameter("CompanionId",id);
                    ps.Invoke();
                    if (ps.HadErrors) throw new InvalidOperationException(ps.Streams.Error[0].ToString());
                }
            }
            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "Floating Cat", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}

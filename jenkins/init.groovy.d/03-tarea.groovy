// Crea la tarea Pipeline "app_docker" que lee el Jenkinsfile del repositorio (solo si no existe).
import jenkins.model.Jenkins
import org.jenkinsci.plugins.workflow.job.WorkflowJob
import org.jenkinsci.plugins.workflow.cps.CpsScmFlowDefinition
import hudson.plugins.git.*

def j = Jenkins.get()
if (j.getItem('app_docker') == null) {
    def scm = new GitSCM(
        [new UserRemoteConfig('https://gitlab.com/johansvsr/app_docker.git', 'origin', null, null)],
        [new BranchSpec('*/main')], null, null, [])
    def def_ = new CpsScmFlowDefinition(scm, 'Jenkinsfile')
    def_.lightweight = true
    def job = j.createProject(WorkflowJob, 'app_docker')
    job.definition = def_
    job.description = 'API Flask + PostgreSQL: construye, levanta los dos contenedores y verifica la operación de ejemplo.'
    job.save()
}

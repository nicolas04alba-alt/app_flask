// Crea el usuario administrador (una sola vez), desactiva el registro y marca el asistente como completado.
import jenkins.model.Jenkins
import jenkins.install.InstallState
import hudson.security.HudsonPrivateSecurityRealm
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy

def j = Jenkins.get()
def claveArchivo = new File(System.getenv('JENKINS_BASE') + '/admin-password.txt')
if (!(j.securityRealm instanceof HudsonPrivateSecurityRealm)) {
    def realm = new HudsonPrivateSecurityRealm(false)   // false = sin registro de usuarios
    realm.createAccount('admin', claveArchivo.text.trim())
    j.securityRealm = realm
    def auth = new FullControlOnceLoggedInAuthorizationStrategy()
    auth.allowAnonymousRead = false
    j.authorizationStrategy = auth
}
j.numExecutors = 1
j.setInstallState(InstallState.INITIAL_SETUP_COMPLETED)
def loc = jenkins.model.JenkinsLocationConfiguration.get()
loc.url = 'http://localhost:8080/'
loc.save()
j.save()
